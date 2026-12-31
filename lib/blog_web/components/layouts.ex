defmodule BlogWeb.Layouts do
  @moduledoc """
  This module holds different layouts used by your application.
  """

  use BlogWeb, :component

  embed_templates "layouts/*"

  attr :slug, :string, required: true
  attr :sections, :list, required: true
  attr :width, :integer, required: true
  attr :height, :integer, required: true
  attr :pad, :any, default: 2.5
  attr :signal, :boolean, default: false, doc: "send a slow signal down the longest trace"
  attr :class, :string, default: nil

  @doc "A post's circuit: one trace per section, as long as the section."
  def circuit(assigns) do
    circuit = Blog.Circuit.layout(assigns.slug, assigns.sections, assigns.width, assigns.height)

    assigns =
      assign(assigns, elements: Blog.Circuit.svg(circuit, assigns.pad), longest: Blog.Circuit.longest(circuit).path)

    ~H"""
    <svg class={["circuit", @class]} viewBox={"0 0 #{@width} #{@height}"} aria-hidden="true" focusable="false">
      {Phoenix.HTML.raw(@elements)}
      <path :if={@signal} class="signal" pathLength="1" d={@longest} />
    </svg>
    """
  end

  @doc "Where an entry on the index joins the line down its left side."
  def branch(assigns) do
    ~H"""
    <svg class="branch" viewBox="0 0 40 20" aria-hidden="true" focusable="false">
      <path class="trace" d="M.5 0V2L13 14.500H31" />
      <circle class="pad" cx="34" cy="14.5" r="3" />
    </svg>
    """
  end

  attr :kind, :atom, required: true
  attr :flash, :map, required: true

  def flash(assigns) do
    message = Phoenix.Flash.get(assigns.flash, assigns.kind)
    assigns = assign(assigns, :message, message)

    ~H"""
    <%= if @message do %>
      <p class={"alert alert-#{@kind}"} role="alert" phx-click="lv:clear-flash" phx-value-key={@kind}>
        {@message}
      </p>
    <% end %>
    """
  end
end
