defmodule Blog.Site do
  @moduledoc """
  What the site says about itself to search engines, link previews and AI agents:
  the head of each page, the author, and the plain-text versions.
  """

  alias Blog.Posts

  @url "https://filipecabaco.com"
  @name "Filipe Cabaco Blog"

  @products [
    %{
      name: "Vitro",
      url: "https://vitro.run",
      about: "testing and debugging web apps from an AI assistant"
    },
    %{
      name: "Sumloop",
      url: "https://sumloop.app",
      about: "every recurring bill a company pays, in one ledger"
    }
  ]

  @pages %{
    home: %{
      path: "",
      title: @name,
      description:
        "Notes by Filipe Cabaço on Elixir, the BEAM and real-time systems: process design, distribution, " <>
          "LiveView, and what breaks once real people use it."
    },
    about: %{
      path: "/about",
      title: "About Filipe Cabaço",
      description:
        "Filipe Cabaço builds real-time infrastructure in Elixir from Lisbon, makes Vitro and Sumloop, " <>
          "and writes here about what had to be worked out the hard way."
    },
    stats: %{
      path: "/open_dashboard",
      title: "Readership",
      description:
        "Open readership numbers for filipecabaco.com: how many times each post on Elixir, the BEAM and " <>
          "real-time systems has been read, updated live as you watch."
    }
  }

  def url, do: @url
  def products, do: @products

  @doc "The head of a page that is not a post. Anything unknown gets the home page's."
  def page(key) do
    page = Map.get(@pages, key, @pages.home)

    Map.merge(page, %{
      url: @url <> page.path,
      type: "website",
      image: @url <> "/images/og-root.png",
      schema: schema(key, page)
    })
  end

  @doc "The head of a post."
  def post(slug, content) do
    url = post_url(slug)
    title = Posts.display_title(slug, content)
    description = Posts.meta_description(content)
    image = "#{@url}/images/posts/#{slug}.png"

    %{
      url: url,
      title: title,
      description: description,
      type: "article",
      image: image,
      markdown: url <> ".md",
      schema: %{
        "@context" => "https://schema.org",
        "@type" => "BlogPosting",
        "headline" => title,
        "description" => description,
        "image" => image,
        "url" => url,
        "datePublished" => Posts.published_date(slug),
        "author" => person(),
        "publisher" => person(),
        "mainEntityOfPage" => %{"@type" => "WebPage", "@id" => url}
      }
    }
  end

  def post_url(slug), do: "#{@url}/post/#{slug}"

  @doc """
  The author. One `@id` everywhere, so every post is read as the same person and
  not as eight people with one name.
  """
  def person do
    %{
      "@type" => "Person",
      "@id" => @url <> "/about#person",
      "name" => "Filipe Cabaço",
      "alternateName" => "Filipe Cabaco",
      "url" => @url <> "/about",
      "sameAs" => [
        "https://github.com/filipecabaco",
        "https://x.com/filipecabaco",
        "https://bsky.app/profile/filipecabaco.com",
        "https://www.linkedin.com/in/filipecabaco"
      ]
    }
  end

  defp schema(:about, page) do
    %{
      "@context" => "https://schema.org",
      "@type" => "ProfilePage",
      "url" => @url <> page.path,
      "name" => page.title,
      "mainEntity" => person()
    }
  end

  defp schema(_key, page) do
    %{
      "@context" => "https://schema.org",
      "@type" => "WebSite",
      "name" => @name,
      "description" => page.description,
      "url" => @url,
      "author" => person()
    }
  end

  @doc "`/llms.txt`: what is here, with a link to the markdown of each post."
  def llms_txt do
    posts =
      for name <- Posts.list_post(nil),
          slug = String.replace(name, ".md", ""),
          content when is_binary(content) <- [Posts.get_post(slug, nil)] do
        "- [#{Posts.display_title(slug, content)}](#{post_url(slug)}.md): #{Posts.meta_description(content)}"
      end

    """
    # filipecabaco.com

    > #{@pages.home.description}

    Written by Filipe Cabaço. Every post is also served as markdown by adding `.md` to its URL.

    ## Posts

    #{Enum.join(posts, "\n")}

    ## Products by the author

    #{Enum.map_join(@products, "\n", &"- [#{&1.name}](#{&1.url}): #{&1.about}")}

    ## More

    - [About](#{@url}/about): who writes this
    - [Atom feed](#{@url}/atom)
    """
  end
end
