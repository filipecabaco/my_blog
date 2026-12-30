defmodule BlogWeb.PlainTextTest do
  use BlogWeb.ConnCase, async: false

  @moduletag capture_log: true

  setup do
    Blog.Posts.invalidate_cache()
    Application.put_env(:blog, :req_options, plug: {Req.Test, Blog.Posts})

    Req.Test.stub(Blog.Posts, fn conn ->
      case conn.request_path do
        "/repos/filipecabaco/my_blog/contents/posts" ->
          Req.Test.json(conn, [%{"name" => "2024-01-15_test_post.md"}])

        "/repos/filipecabaco/my_blog/contents/posts/2024-01-15_test_post.md" ->
          Req.Test.json(conn, %{"download_url" => "http://test.local/raw/test.md"})

        "/raw/test.md" ->
          Plug.Conn.send_resp(conn, 200, "# Test Post\ntags: elixir\n\nA test post")
      end
    end)

    Req.Test.allow(Blog.Posts, self(), Process.whereis(Blog.Posts))
    Blog.Posts.refresh()

    on_exit(fn ->
      Application.delete_env(:blog, :req_options)
      Blog.Posts.invalidate_cache()
    end)
  end

  test "llms.txt lists each post with its markdown", %{conn: conn} do
    conn = get(conn, "/llms.txt")

    assert response_content_type(conn, :txt) =~ "text/plain"
    body = response(conn, 200)
    assert body =~ "- [Test Post](https://filipecabaco.com/post/2024-01-15_test_post.md): A test post"
    assert body =~ "https://vitro.run"
    assert body =~ "https://sumloop.app"
  end

  test "a post is served as markdown", %{conn: conn} do
    conn = get(conn, "/post/2024-01-15_test_post.md")

    assert ["text/markdown" <> _] = get_resp_header(conn, "content-type")
    body = response(conn, 200)
    assert body =~ "# Test Post\n\nBy Filipe Cabaço, 2024-01-15."
    refute body =~ "tags:"
  end

  test "a post that does not exist is a 404", %{conn: conn} do
    assert conn |> get("/post/2020-01-01_nothing.md") |> response(404)
  end
end
