defmodule Blog.Media do
  @moduledoc """
  The images of a post. A GIF is megabytes where the same clip as video is a tenth
  of that, so a post names the original and gets the light copy if there is one next
  to it: `x.mp4` for `x.gif`, `x.webp` for `x.png`. `scripts/light_images.exs` makes
  them. The size is read from the original, so the page does not jump as it loads.
  """

  @spec html(String.t(), String.t()) :: String.t()
  def html("/images/" <> name = url, alt) do
    file = Path.join(dir(), Path.basename(name))
    size = size(file)

    case light(url, file) do
      {:video, src} ->
        # It plays once it is on screen: see the Clip hook. The controls let it be stopped.
        ~s(<video id="clip-#{escape(Path.basename(name, ".gif"))}" class="clip" phx-hook="Clip" src="#{escape(src)}"#{size} ) <>
          ~s(aria-label="#{escape(alt)}" muted loop playsinline controls preload="none"></video>)

      {:image, src} ->
        img(src, alt, size)
    end
  end

  def html(url, alt), do: img(url, alt, "")

  defp img(src, alt, size),
    do: ~s(<img src="#{escape(src)}" alt="#{escape(alt)}"#{size} loading="lazy" decoding="async">)

  defp light(url, file) do
    ext = Path.extname(url)

    cond do
      ext == ".gif" and File.exists?(Path.rootname(file) <> ".mp4") -> {:video, static(Path.rootname(url) <> ".mp4")}
      ext == ".png" and File.exists?(Path.rootname(file) <> ".webp") -> {:image, static(Path.rootname(url) <> ".webp")}
      File.exists?(file) -> {:image, static(url)}
      true -> {:image, url}
    end
  end

  # The address with a digest in it, which a browser can keep for good.
  defp static(url), do: BlogWeb.Endpoint.static_path(url)

  defp size(file) do
    case File.open(file, [:read, :binary], &IO.binread(&1, 24)) do
      {:ok, <<"GIF8", _::16, w::little-16, h::little-16, _::binary>>} -> dimensions(w, h)
      {:ok, <<137, "PNG\r\n", 26, "\n", _::32, "IHDR", w::32, h::32>>} -> dimensions(w, h)
      _ -> ""
    end
  end

  defp dimensions(width, height), do: ~s( width="#{width}" height="#{height}")

  defp dir, do: Application.app_dir(:blog, "priv/static/images")
  defp escape(text), do: text |> Phoenix.HTML.html_escape() |> Phoenix.HTML.safe_to_string()
end
