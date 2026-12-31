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

  describe "before the posts have been fetched" do
    setup do
      Blog.Posts.invalidate_cache()
    end

    for path <- ~w(/ /post/2024-01-15_test_post /post/2024-01-15_test_post.md /images/posts/2024-01-15_test_post.png
                   /atom /sitemap.xml /llms.txt) do
      test "#{path} asks to be tried again", %{conn: conn} do
        conn = get(conn, unquote(path))

        assert response(conn, 503)
        assert [_] = get_resp_header(conn, "retry-after")
      end
    end

    test "a post page does not claim the post is missing", %{conn: conn} do
      html = conn |> get("/post/2024-01-15_test_post") |> html_response(503)

      assert html =~ "still loading"
      refute html =~ "Error 404"
    end

    test "pages that need no posts are served", %{conn: conn} do
      assert conn |> get("/about") |> html_response(200)
    end

    test "a request waits for posts that are on their way", %{conn: conn} do
      Application.put_env(:blog, :posts_wait, 5_000)
      on_exit(fn -> Application.put_env(:blog, :posts_wait, 0) end)

      request = Task.async(fn -> get(conn, "/llms.txt") end)
      refute Task.yield(request, 100)
      Blog.Posts.refresh()

      assert request |> Task.await() |> response(200) =~ "Test Post"
    end
  end
end
