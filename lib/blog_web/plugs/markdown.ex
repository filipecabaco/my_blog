defmodule BlogWeb.Plugs.Markdown do
  @moduledoc """
  Serves a post as markdown at `/post/<slug>.md`. A plug and not a route, because
  the router cannot match on the end of a path segment.
  """
  @behaviour Plug

  import Plug.Conn

  alias Blog.Posts
  alias Blog.Site

  @impl true
  def init(opts), do: opts

  @impl true
  def call(%Plug.Conn{method: "GET", path_info: ["post", file]} = conn, _opts) do
    case String.split(file, ~r/\.md\z/) do
      [slug, ""] -> conn |> send_post(slug, Posts.get_post(slug)) |> halt()
      _ -> conn
    end
  end

  def call(conn, _opts), do: conn

  defp send_post(conn, slug, content) when is_binary(content) do
    conn
    |> put_resp_content_type("text/markdown")
    |> put_resp_header("link", ~s(<#{Site.post_url(slug)}>; rel="canonical"))
    |> send_resp(200, Posts.plain(content, "By Filipe Cabaço, #{Posts.date(slug)}. #{Site.post_url(slug)}"))
  end

  defp send_post(conn, _slug, _missing), do: send_resp(conn, 404, "Not Found")
end
