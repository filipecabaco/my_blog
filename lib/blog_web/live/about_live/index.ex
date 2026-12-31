defmodule BlogWeb.AboutLive.Index do
  use BlogWeb, :live_view

  @impl true
  def mount(_params, _session, socket), do: {:ok, assign(socket, page_title: "About", head: Blog.Site.page(:about))}

  @impl true
  def render(assigns) do
    ~H"""
    <main class="frame" id="main">
      <aside class="rail post__rail">
        <div class="rail__sticky">
          <div class="rail__block">
            <span class="label">Elsewhere</span>
            <a class="rail__value" href="https://github.com/filipecabaco">GitHub</a>
            <a class="rail__value" href="https://x.com/filipecabaco">X</a>
            <a class="rail__value" href="https://bsky.app/profile/filipecabaco.com">Bluesky</a>
            <a class="rail__value" href="https://www.linkedin.com/in/filipecabaco">LinkedIn</a>
          </div>
          <div class="rail__block">
            <span class="label">Building</span>
            <a :for={product <- Blog.Site.products()} class="rail__value" href={Blog.Site.tag(product.url, "about")}>{product.name}</a>
          </div>
          <div class="rail__block">
            <span class="label">This site</span>
            <a class="rail__value" href="https://github.com/filipecabaco/my_blog">Source</a>
            <a class="rail__value" href="/atom">Atom feed</a>
          </div>
        </div>
      </aside>

      <article class="post">
        <header class="post__header">
          <h1 class="post__title">Filipe Cabaço</h1>
          <p class="post__standfirst">
            Notes on the BEAM, real-time systems, and the things that break when
            you put them in front of people.
          </p>
        </header>

        <div class="prose">
          <p>
            I build real-time infrastructure in Elixir, mostly the kind that has to
            stay up while thousands of connections come and go. Lisbon based.
          </p>
          <p>
            What ends up here is whatever I had to work out the hard way: process
            design, distribution, the gap between a thing that runs on a laptop and
            a thing that survives contact with real traffic.
          </p>
          <p>
            I also make two products. <a href={Blog.Site.tag("https://vitro.run", "about")}>Vitro</a> lets an AI
            assistant test and debug a web app while your team watches the run. <a href={Blog.Site.tag("https://sumloop.app", "about")}>Sumloop</a> keeps every recurring bill a
            company pays in one ledger and points out the ones counted twice.
          </p>
          <p>
            This blog runs on Phoenix LiveView and holds a process for every reader
            currently on a page. That is what the lit points beside a post are: other
            people, roughly where they have read to.
          </p>
          <p>
            The circuit next to each post is its outline. Every section is one trace,
            and the longer the section, the longer the trace.
          </p>
        </div>

        <footer class="post__footer">
          <.link navigate={~p"/"} class="masthead__link">&larr; All posts</.link>
          <a class="masthead__link" href="mailto:filipecabaco@gmail.com">filipecabaco@gmail.com</a>
        </footer>
      </article>
    </main>
    """
  end
end
