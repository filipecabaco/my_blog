defmodule Blog.Card do
  @moduledoc """
  Builds the 1200x630 share card for a post as SVG, and rasterises it to PNG.

  Cards are produced on request rather than checked in, so a post's card can
  never fall out of step with its title or the brand. Results are cached
  against a hash of the post content, so a card is only drawn once per revision.
  """

  require Logger

  alias Blog.Circuit

  @width 1200
  @height 630
  @table __MODULE__

  # Brand tokens, resolved from OKLCH to sRGB: librsvg does not parse oklch().
  @paper "#0a0705"
  @ink "#f7f1ea"
  @ink_3 "#aea8a3"
  @trace "#6f6964"

  # Bumped when the drawing changes, so an old card is not served from a cache.
  @design 2

  @doc """
  The PNG bytes for a post, drawn on first use and cached against `revision`.
  """
  @spec png(String.t(), map()) :: {:ok, binary(), String.t()} | {:error, term()}
  def png(slug, post) do
    revision = revision(slug, post)

    case lookup(revision) do
      {:ok, png} ->
        {:ok, png, revision}

      :miss ->
        with {:ok, png} <- rasterise(svg(slug, post)) do
          store(revision, png)
          {:ok, png, revision}
        end
    end
  end

  @doc "A short, stable tag for a card's current content."
  @spec revision(String.t(), map()) :: String.t()
  def revision(slug, post) do
    :crypto.hash(:sha256, :erlang.term_to_binary({@design, slug, post.title, post.date, post.reading_time, post.sections}))
    |> Base.url_encode64(padding: false)
    |> binary_part(0, 16)
  end

  @spec svg(String.t(), map()) :: String.t()
  def svg(slug, post) do
    {size, lines} = fit(post.title)
    leading = round(size * 1.06)
    baseline = 372 - (length(lines) - 1) * leading

    titles =
      lines
      |> Enum.with_index()
      |> Enum.map_join("", fn {line, index} ->
        ~s(<text x="72" y="#{baseline + index * leading}" class="title">#{escape(line)}</text>)
      end)

    circuit = slug |> Circuit.layout(post.sections, @width - 144, 150) |> Circuit.svg(5)

    """
    <svg xmlns="http://www.w3.org/2000/svg" width="#{@width}" height="#{@height}" viewBox="0 0 #{@width} #{@height}">
      <style>
        .title { font-family: "Space Mono"; font-weight: 700; font-size: #{size}px; letter-spacing: -0.03em; fill: #{@ink}; }
        .label { font-family: "Space Mono"; font-size: 22px; fill: #{@ink_3}; }
        .chip, .trace { fill: none; stroke: #{@trace}; stroke-width: 2; }
        .pad { fill: #{@paper}; stroke: #{@ink}; stroke-width: 2; }
      </style>

      <rect width="#{@width}" height="#{@height}" fill="#{@paper}" />

      <text x="72" y="82" class="label">filipecabaco.com</text>

      #{titles}

      <g transform="translate(72, 426)">#{circuit}</g>
      <text x="#{@width - 72}" y="82" class="label" text-anchor="end">#{escape(caption(post))}</text>
    </svg>
    """
  end

  defp rasterise(svg) do
    with {:ok, binary} <- run_rsvg(svg) do
      {:ok, binary}
    end
  end

  defp run_rsvg(svg) do
    case System.find_executable("rsvg-convert") do
      nil ->
        Logger.error("rsvg-convert not found; cannot render share cards")
        {:error, :no_rasteriser}

      binary ->
        input = Path.join(System.tmp_dir!(), "card-#{System.unique_integer([:positive])}.svg")
        output = input <> ".png"
        File.write!(input, svg)

        try do
          args = ["--width", "#{@width}", "--height", "#{@height}", "--format", "png", "--output", output, input]

          case System.cmd(binary, args, env: font_env(), stderr_to_stdout: true) do
            {_, 0} -> {:ok, File.read!(output)}
            {message, code} -> {:error, {:rsvg, code, message}}
          end
        after
          File.rm(input)
          File.rm(output)
        end
    end
  end

  # Point fontconfig at the fonts shipped in priv, so the card renders with the
  # site's typefaces whether or not they are installed on the host.
  defp font_env do
    dir = Application.app_dir(:blog, "priv/fonts")
    cache = Path.join(System.tmp_dir!(), "fontconfig")
    conf = Path.join(cache, "fonts.conf")

    File.mkdir_p!(cache)

    unless File.exists?(conf) do
      File.write!(conf, """
      <?xml version="1.0"?>
      <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
      <fontconfig>
        <dir>#{dir}</dir>
        <cachedir>#{cache}</cachedir>
      </fontconfig>
      """)
    end

    [{"FONTCONFIG_FILE", conf}]
  end

  # The line length that fits the card at each size.
  @steps [{84, 20}, {70, 25}, {60, 29}]

  defp fit(title) do
    Enum.find_value(@steps, fn {size, limit} ->
      lines = wrap(title, limit)
      if length(lines) <= 3 and Enum.all?(lines, &(String.length(&1) <= limit)), do: {size, lines}
    end) || {52, wrap(title, 33)}
  end

  # SVG has no line breaking, so the title is wrapped here.
  defp wrap(title, limit) do
    title
    |> String.split(~r/\s+/, trim: true)
    |> Enum.reduce([], fn word, acc ->
      case acc do
        [] ->
          [word]

        [current | rest] ->
          candidate = current <> " " <> word
          if String.length(candidate) <= limit, do: [candidate | rest], else: [word, current | rest]
      end
    end)
    |> Enum.reverse()
    |> Enum.take(4)
  end

  defp caption(%{reading_time: nil}), do: ""
  defp caption(post), do: "#{post.date} / #{post.reading_time} min read"

  defp escape(text) do
    text
    |> to_string()
    |> String.replace("&", "&amp;")
    |> String.replace("<", "&lt;")
    |> String.replace(">", "&gt;")
  end

  @doc """
  Creates the card cache. Called from the application master so the table
  outlives the request processes that read and write it.
  """
  def init_cache do
    if :ets.whereis(@table) == :undefined do
      :ets.new(@table, [:named_table, :set, :public, read_concurrency: true])
    end

    :ok
  end

  defp lookup(revision) do
    case :ets.lookup(@table, revision) do
      [{^revision, png}] -> {:ok, png}
      _ -> :miss
    end
  rescue
    ArgumentError -> :miss
  end

  defp store(revision, png) do
    :ets.insert(@table, {revision, png})
    :ok
  rescue
    ArgumentError -> :ok
  end
end
