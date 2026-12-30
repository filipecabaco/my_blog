defmodule BlogWeb.LlmsController do
  use Phoenix.Controller, formats: []

  import Plug.Conn

  def index(conn, _) do
    conn
    |> put_resp_content_type("text/plain")
    |> text(Blog.Site.llms_txt())
  end
end
