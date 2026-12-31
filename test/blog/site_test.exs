defmodule Blog.SiteTest do
  use ExUnit.Case, async: true

  alias Blog.Site

  @tags "utm_source=filipecabaco.com&utm_medium=blog&utm_campaign=a_post"

  describe "tag/2" do
    test "keeps the path, the query and the fragment" do
      assert Site.tag("https://vitro.run/compare", "a_post") == "https://vitro.run/compare?#{@tags}"
      assert Site.tag("https://sumloop.app/login?signup=1", "a_post") == "https://sumloop.app/login?signup=1&#{@tags}"
      assert Site.tag("https://vitro.run/docs#setup", "a_post") == "https://vitro.run/docs?#{@tags}#setup"
    end

    test "leaves other sites and links that are already tagged alone" do
      for url <- ["https://github.com/a", "https://notvitro.run", "https://vitro.run/?utm_source=x"] do
        assert Site.tag(url, "a_post") == url
      end
    end
  end

  test "tag_links/2 tags links in a post and nothing in its code" do
    {:ok, html, _} =
      Blog.Markdown.render("""
      [Try it](https://sumloop.app/login?signup=1&plan=a) or [read](https://hexdocs.pm).

      ```html
      <a href="https://vitro.run">Vitro</a>
      ```
      """)

    tagged = Site.tag_links(html, "a_post")
    escaped = String.replace(@tags, "&", "&amp;")

    assert tagged =~ ~s(href="https://sumloop.app/login?signup=1&amp;plan=a&amp;#{escaped}")
    assert tagged =~ ~s(href="https://hexdocs.pm")
    assert length(String.split(tagged, "utm_source")) == 2
  end

  test "the home description fits in a search result" do
    assert String.length(Site.page(:home).description) <= 160
  end
end
