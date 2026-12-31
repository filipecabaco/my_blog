defmodule Blog.Markdown do
  @moduledoc """
  Renders post markdown to HTML with MDEx, highlighting code fences with Lumis and
  collecting the headings for the contents rail.

  Raw HTML in a post is left out, which is MDEx's default.
  """

  require Logger

  alias Lumis.Formatter

  @type heading :: %{level: 2 | 3, id: String.t(), text: String.t()}

  # Every language a post can use, and the ones those can hold inside them. Each
  # needs its `lumis_wasm_*` package in `mix.exs`; any other is shown as plain text.
  @languages ~w(elixir heex eex html css javascript json xml bash diff comment)

  @options [
    extension: [table: true, strikethrough: true, autolink: true]
  ]

  @doc "The languages to load at boot, so that no reader waits for them."
  def languages, do: @languages

  @doc """
  Renders markdown to `{:ok, html, headings}`, or `{:error, reason}`.
  """
  @spec render(String.t()) :: {:ok, String.t(), [heading()]} | {:error, String.t()}
  def render(markdown) when is_binary(markdown) do
    with {:ok, document} <- MDEx.parse_document(markdown, @options),
         headings = headings(document),
         {:ok, html} <- document |> update() |> MDEx.to_html() do
      {:ok, html, headings}
    else
      {:error, reason} ->
        Logger.error("Failed to render markdown: #{inspect(reason)}")
        {:error, "Failed to render markdown"}
    end
  end

  defp update(document) do
    document = MDEx.traverse_and_update(document, &convert/1)
    %{document | nodes: Enum.flat_map(document.nodes, &wrap/1)}
  end

  defp convert(%MDEx.Heading{level: level} = heading) when level in [2, 3] do
    text = text_of(heading)
    id = slug(text)
    anchor = ~s(<a class="heading__anchor" href="##{id}" aria-label="Link to #{escape(text)}">#</a>)

    # MDEx only writes an id when it is also told to let raw HTML through, so the
    # heading is rendered here and given one.
    tag = "<h#{level}"
    html = MDEx.to_html!(%{heading | nodes: heading.nodes ++ [%MDEx.Raw{literal: anchor}]})

    %MDEx.Raw{literal: String.replace_prefix(html, tag <> ">", ~s(#{tag} id="#{id}">)) <> "\n"}
  end

  defp convert(%MDEx.CodeBlock{} = block) do
    lang = language(block.info)

    %MDEx.Raw{
      literal:
        ~s(<div class="code">#{code_bar(lang)}<pre><code class="code__source">) <>
          highlight(String.trim_trailing(block.literal, "\n"), lang) <> "</code></pre></div>\n"
    }
  end

  defp convert(%MDEx.Image{} = image), do: %MDEx.Raw{literal: Blog.Media.html(image.url, text_of(image))}
  defp convert(node), do: node

  # A wide table scrolls inside its own box and not the page.
  defp wrap(%MDEx.Table{} = table),
    do: [%MDEx.Raw{literal: ~s(<div class="table-scroll">)}, table, %MDEx.Raw{literal: "</div>\n"}]

  defp wrap(node), do: [node]

  defp code_bar(lang) do
    label = if lang, do: ~s(<span class="code__lang">#{escape(lang)}</span>), else: ""

    ~s(<div class="code__bar">#{label}<button type="button" class="code__copy" data-copy="true" ) <>
      ~s(aria-label="Copy code to clipboard">copy</button></div>)
  end

  defp highlight(source, lang) when lang in @languages do
    case Lumis.highlight(source, formatter: {:html_linked, language: lang, structure: :inline}) do
      {:ok, html} ->
        html

      {:error, reason} ->
        Logger.warning("Failed to highlight #{lang} block: #{inspect(reason)}")
        escape(source)
    end
  end

  defp highlight(source, _lang), do: escape(source)

  defp language(info), do: info |> String.split(~r/[\s,{]/, trim: true) |> List.first()

  defp headings(document) do
    for %MDEx.Heading{level: level} = heading when level in [2, 3] <- document do
      text = text_of(heading)
      %{level: level, id: slug(text), text: text}
    end
  end

  defp text_of(%{literal: text}), do: text
  defp text_of(%{nodes: nodes}), do: Enum.map_join(nodes, &text_of/1)
  defp text_of(%MDEx.SoftBreak{}), do: " "
  defp text_of(_node), do: ""

  defp slug(text) do
    text
    |> String.downcase()
    |> String.replace(~r/[^\p{L}\p{N}]+/u, "-")
    |> String.trim("-")
    |> case do
      "" -> "section"
      slug -> slug
    end
  end

  defp escape(text), do: Formatter.HTML.escape(text)
end
