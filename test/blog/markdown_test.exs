defmodule Blog.MarkdownTest do
  use ExUnit.Case, async: true

  alias Blog.Markdown

  defp html(markdown) do
    {:ok, html, _headings} = Markdown.render(markdown)
    html
  end

  test "has a parser for every language it offers to highlight" do
    assert Lumis.Languages.load(Markdown.languages()) == :ok
  end

  test "highlights code, and shows an unknown language as it is" do
    assert html("```elixir\ndef a, do: \"<b>\"\n```") =~ ~s(<span class="l-keyword-function">def</span>)
    assert html("```text\n<b> & c\n```") =~ ~s(<code class="code__source">&lt;b&gt; &amp; c</code>)
    assert html("```\nplain\n```") =~ ~s(<code class="code__source">plain</code>)
  end

  test "gives headings an id, an anchor and a place in the contents" do
    {:ok, html, headings} = Markdown.render("## The `one` & *only*\n\ntext\n\n### Más\n\n#### No")

    assert headings == [%{level: 2, id: "the-one-only", text: "The one & only"}, %{level: 3, id: "más", text: "Más"}]
    assert html =~ ~s(<h2 id="the-one-only">)
    assert html =~ ~s(href="#the-one-only" aria-label="Link to The one &amp; only">#</a></h2>)
    assert html =~ "<h4>No</h4>"
  end

  test "keeps the punctuation as it was written" do
    assert html(~s(It's "fine"...)) =~ "It's &quot;fine&quot;..."
  end

  test "lets a table scroll in its own box" do
    assert html("| a |\n|---|\n| 1 |") =~ ~r/<div class="table-scroll">\s*<table>.*<\/table>\s*<\/div>/s
  end

  test "leaves out raw HTML and script links" do
    html = html("<script>alert(1)</script>\n\n[x](javascript:alert(1))\n\n![\"onerror=](a\"b.png)")

    refute html =~ "<script"
    refute html =~ "javascript:"
    refute html =~ ~s(a"b)
  end

  describe "images" do
    test "a GIF with a video next to it plays as the video, at its own size" do
      html = html("![A counter](/images/img5.gif)")

      assert html =~ ~r/<video id="clip-img5"[^>]* phx-hook="Clip" src="[^"]*img5[^"]*\.mp4[^"]*" width="1280" height="800"/
      assert html =~ ~s(aria-label="A counter")
    end

    test "a PNG is served as its WebP" do
      assert html("![Alt](/images/img1.png)") =~ ~r/<img src="[^"]*img1[^"]*\.webp[^"]*" alt="Alt" width="512" height="232"/
    end

    test "any other image is left alone" do
      assert html("![Alt](/images/nope.png)") =~ ~s(<img src="/images/nope.png" alt="Alt" loading="lazy")
      assert html("![Alt](https://example.com/a.png)") =~ ~s(<img src="https://example.com/a.png")
    end
  end
end
