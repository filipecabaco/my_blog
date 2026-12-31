defmodule BlogWeb.Plugs.AwaitPosts do
  @moduledoc """
  Keeps a crawler from being told that a post is gone, or that there are none,
  while the posts are still being fetched after a boot.

  A request that needs them waits a few seconds. If they are still not there the
  answer is a 503 with `Retry-After`, which search engines take as "come back" and
  not as "remove this". A post that is not published is a 404, page included.
  """
  @behaviour Plug

  import Plug.Conn

  alias Blog.Posts

  @poll 50
  @retry_after "10"

  @impl true
  def init(opts), do: opts

  @impl true
  def call(%Plug.Conn{method: "GET"} = conn, _opts) do
    # A preview reads its branch straight from GitHub, not from the cache.
    if Map.has_key?(fetch_query_params(conn).query_params, "pr"), do: conn, else: check(conn, conn.path_info)
  end

  def call(conn, _opts), do: conn

  defp check(conn, []), do: conn |> page(await(&all/0))
  defp check(conn, [file]) when file in ~w(atom sitemap.xml llms.txt), do: conn |> file(await(&all/0))

  defp check(conn, ["post", slug]) do
    if String.ends_with?(slug, ".md"),
      do: file(conn, await_post(String.replace_suffix(slug, ".md", ""))),
      else: page(conn, await_post(slug))
  end

  defp check(conn, ["images", "posts", slug]), do: file(conn, await_post(String.replace_suffix(slug, ".png", "")))
  defp check(conn, _path), do: conn

  # A page still renders, to say what happened to whoever is reading it.
  defp page(conn, :loaded), do: conn
  defp page(conn, :missing), do: put_status(conn, 404)
  defp page(conn, :loading), do: conn |> put_resp_header("retry-after", @retry_after) |> put_status(503)

  defp file(conn, :loading) do
    conn
    |> put_resp_header("retry-after", @retry_after)
    |> send_resp(503, "Posts are still loading")
    |> halt()
  end

  defp file(conn, _status), do: conn

  defp all, do: if(Posts.loaded?(), do: :loaded, else: :loading)

  defp await_post(slug), do: await(fn -> Posts.status(slug) end)

  defp await(status), do: await(status, Application.get_env(:blog, :posts_wait, 5_000))

  # Once everything has been tried, waiting will not change the answer.
  defp await(status, left) do
    case status.() do
      :loading when left > 0 ->
        if Posts.loaded?() do
          status.()
        else
          Process.sleep(@poll)
          await(status, left - @poll)
        end

      status ->
        status
    end
  end
end
