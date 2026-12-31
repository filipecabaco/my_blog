defmodule BlogWeb.PostLive.Index do
  use BlogWeb, :live_view

  alias Blog.Posts
  alias Blog.ReadTag
  import BlogWeb.Layouts, only: [flash: 1, circuit: 1, branch: 1]

  @impl true
  def mount(params, _, socket) do
    if connected?(socket), do: BlogWeb.Endpoint.subscribe("read_tag")

    pr = Map.get(params, "pr")
    branch = if pr, do: resolve_branch(pr)

    {:ok,
     assign(socket, %{
       posts: list_post(branch),
       pr: pr,
       reading_now: ReadTag.Supervisor.count()
     })}
  end

  @impl true
  def handle_info(%{topic: "read_tag", event: event}, socket) when event in ["new_tag", "delete_tag"] do
    {:noreply, assign(socket, :reading_now, ReadTag.Supervisor.count())}
  end

  def handle_info(_, socket), do: {:noreply, socket}

  defp resolve_branch(pr_number) do
    case Posts.pr_branch(pr_number) do
      {:ok, branch} -> branch
      {:error, _} -> nil
    end
  end

  @impl true
  def render(%{posts: []} = assigns) do
    ~H"""
    <main class="frame" id="main">
      <section class="notice">
        <h1 class="notice__title">Nothing to read yet</h1>
        <p class="notice__body">
          Posts are pulled from GitHub and none came back. If you are running this
          locally, set <code>GITHUB_API_TOKEN</code> and restart.
        </p>
        <div class="notice__actions">
          <a class="button" href="https://github.com/filipecabaco/my_blog">Read them on GitHub</a>
        </div>
      </section>
    </main>
    """
  end

  def render(assigns) do
    [lead | rest] = assigns.posts
    assigns = assign(assigns, lead: lead, rest: rest)

    ~H"""
    <main class="index" id="main">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.link navigate={post_path(@lead, @pr)} class="lead">
        <.branch />
        <h2 class="lead__title">{@lead.title}</h2>
        <p class="lead__summary">{@lead.description}</p>
        <.circuit slug={@lead.slug} sections={@lead.sections} width={1100} height={190} pad={3.5} class="lead__circuit" signal />
        <div class="lead__foot">
          <time class="plate" datetime={@lead.date}>{@lead.date}</time>
          <span class="plate">{@lead.reading_time} min</span>
          <span :if={@reading_now > 0} class="plate presence__count">{@reading_now} reading now</span>
        </div>
      </.link>

      <.link :for={post <- @rest} navigate={post_path(post, @pr)} class="entry">
        <.branch />
        <div class="entry__body">
          <h2 class="entry__title">{post.title}</h2>
          <p class="entry__summary">{post.description}</p>
        </div>
        <.circuit slug={post.slug} sections={post.sections} width={210} height={76} pad={2} class="entry__circuit" />
        <div class="entry__meta">
          <time class="plate" datetime={post.date}>{post.date}</time>
          <span class="plate">{post.reading_time} min</span>
        </div>
      </.link>
    </main>
    """
  end

  defp post_path(post, nil), do: ~p"/post/#{post.slug}"
  defp post_path(post, pr), do: ~p"/post/#{post.slug}?pr=#{pr}"

  defp list_post(branch) do
    Posts.list_post(branch)
    |> Enum.map(&String.replace(&1, ".md", ""))
    |> Enum.map(&summarise(&1, branch))
  end

  defp summarise(slug, branch) do
    case Posts.get_post(slug, branch) do
      content when is_binary(content) ->
        %{
          slug: slug,
          title: Posts.display_title(slug, content),
          date: Posts.date(slug),
          description: Posts.meta_description(content),
          sections: Posts.sections(content),
          reading_time: Posts.reading_time(content)
        }

      _ ->
        %{slug: slug, title: Posts.display_title(slug, ""), date: Posts.date(slug), description: "", sections: [], reading_time: 1}
    end
  end
end
