defmodule BlogWeb.Router do
  use BlogWeb, :router

  pipeline :browser do
    plug(:accepts, ["html"])
    plug(:fetch_session)
    plug(:fetch_live_flash)
    plug(:put_root_layout, html: {BlogWeb.Layouts, :root})
    plug(:protect_from_forgery)
    plug(:put_secure_browser_headers)
  end

  pipeline :api do
    plug(:accepts, ["json"])
  end

  scope "/", BlogWeb do
    pipe_through(:browser)
    get("/pr/:pr/images/*path", PRImageController, :show)
    get("/images/posts/:slug", CardController, :show)
    get("/images/og-root.png", CardController, :root)
    live("/", PostLive.Index, :index)
    live("/about", AboutLive.Index, :index)
    live("/post/:title", PostLive.Show, :show)
    live("/open_dashboard", OpenDashboardLive.Index, :index)
    get("/atom", FeedController, :index)
    get("/sitemap.xml", SitemapController, :index)
    get("/llms.txt", LlmsController, :index)
  end

  # Other scopes may use custom stacks.
  # scope "/api", BlogWeb do
  #   pipe_through :api
  # end

  # Enables LiveDashboard only for development
  #
  # If you want to use the LiveDashboard in production, you should put
  # it behind authentication and allow only admins to access it.
  # If your application does not have an admins-only section yet,
  # you can use Plug.BasicAuth to set up some basic authentication
  # as long as you are also using SSL (which you should anyway).
  if Mix.env() in [:dev, :test] do
    import Phoenix.LiveDashboard.Router

    scope "/" do
      pipe_through(:browser)

      live_dashboard("/dashboard", metrics: BlogWeb.Telemetry)
    end
  end
end
