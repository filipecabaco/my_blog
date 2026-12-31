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
      about: "testing and debugging web apps from an AI assistant",
      category: "DeveloperApplication"
    },
    %{
      name: "Sumloop",
      url: "https://sumloop.app",
      about: "every recurring bill a company pays, in one ledger",
      category: "BusinessApplication"
    }
  ]

  @product_hosts Enum.map(@products, &URI.parse(&1.url).host)

  @pages %{
    home: %{
      path: "",
      title: @name,
      description:
        "Filipe Cabaço on Elixir and real-time systems, testing web apps with AI assistants, and tracking " <>
          "software spend, from building Vitro and Sumloop."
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

  @doc """
  A product link that says it came from here, and from which part of the site or
  which post. Any other link comes back as it was. Only for links a reader clicks:
  what crawlers and agents read keeps the plain address.
  """
  @spec tag(String.t(), String.t()) :: String.t()
  def tag(url, campaign) do
    uri = URI.parse(url)
    query = URI.decode_query(uri.query || "")

    if uri.host in @product_hosts and not Map.has_key?(query, "utm_source") do
      uri
      |> URI.append_query(URI.encode_query(utm_source: "filipecabaco.com", utm_medium: "blog", utm_campaign: campaign))
      |> URI.to_string()
    else
      url
    end
  end

  @doc "Tags every product link in a rendered post, so none has to be tagged by hand."
  @spec tag_links(String.t(), String.t()) :: String.t()
  def tag_links(html, campaign) do
    Regex.replace(~r/(<a\s[^>]*?href=")(https:[^"]+)(")/, html, fn _, before, href, rest ->
      url = href |> String.replace("&amp;", "&") |> tag(campaign) |> String.replace("&", "&amp;")
      before <> url <> rest
    end)
  end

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
    graph(%{
      "@type" => "ProfilePage",
      "url" => @url <> page.path,
      "name" => page.title,
      "mainEntity" => person()
    })
  end

  defp schema(_key, page) do
    graph(%{
      "@type" => "WebSite",
      "name" => @name,
      "description" => page.description,
      "url" => @url,
      "author" => person()
    })
  end

  # The products point back at the author's `@id`, which is what ties the person,
  # the blog and the products together.
  defp graph(page) do
    products =
      for product <- @products do
        %{
          "@type" => "SoftwareApplication",
          "@id" => product.url <> "/#software",
          "name" => product.name,
          "url" => product.url,
          "description" => product.about,
          "applicationCategory" => product.category,
          "creator" => %{"@id" => person()["@id"]}
        }
      end

    %{"@context" => "https://schema.org", "@graph" => [page | products]}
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
