defmodule Blog.Circuit do
  @moduledoc """
  The drawing beside each post: a chip with one trace per section, each trace as
  long as its section. The slug's hash decides where the traces bend, so two posts
  with the same outline still differ, and one post always draws the same circuit.
  """

  import Bitwise

  @max_traces 10
  # Traces that turn 45 degrees together keep their spacing if each turns this
  # share of the pitch after its neighbour.
  @stagger 0.414

  @type trace :: %{path: String.t(), points: [{float(), float()}], x: float(), y: float(), share: float()}
  @type t :: %{width: number(), height: number(), chip: map(), traces: [trace()]}

  @doc "Lays out the circuit for a post in a box of `width` by `height`."
  @spec layout(String.t(), [pos_integer()], number(), number()) :: t()
  def layout(slug, sections, width, height) do
    sections = sections |> Enum.take(@max_traces) |> then(&if &1 == [], do: [1], else: &1)
    <<a, b, c, d, _rest::binary>> = :crypto.hash(:sha256, slug)

    count = length(sections)
    first = 1 + rem(a, 2)
    second = 1 + rem(b, 3)
    down? = (c &&& 1) == 1

    # Room for the lanes, plus the lanes the bus shifts by.
    pitch = min(height / (count + 3), height / 6)
    span = (count - 1) * pitch
    top = (height - span) / 2
    chip = min(width * 0.09, height * 0.45)
    longest = Enum.max(sections)

    turn1 = chip + width * (0.1 + rem(c, 16) / 160)
    turn2 = chip + width * (0.42 + rem(d, 20) / 110)
    {first, second} = if down?, do: {first, -second}, else: {-first, second}

    draw = fn {one, two, moved} ->
      bends = [{turn1 + width * moved, one}, {turn2 + width * moved, two}]

      for {size, index} <- Enum.with_index(sections) do
        share = size / longest
        finish = chip + width * 0.06 + share * (width - chip - width * 0.06 - 6)
        index |> trace(count, top + index * pitch, pitch, chip, finish, bends) |> Map.put(:share, share)
      end
    end

    # The bends the hash asked for, or the nearest that keep every trace apart.
    wanted = [{first, second}, {first, -second}, {-first, second}, {first, 1}, {first, -1}, {-first, 1}, {-first, -1}, {first, 0}, {-first, 0}]

    choices =
      for {one, two} <- wanted, abs(one + two) <= 2, moved <- [0, 0.06, -0.06, 0.12], do: {one, two, moved}

    traces =
      choices
      |> Stream.map(draw)
      |> Enum.find(draw.({0, 0, 0}), &apart?(&1, pitch, width))

    %{
      width: width,
      height: height,
      chip: %{x: 0.75, y: top - pitch * 0.8, width: chip - 6, height: span + pitch * 1.6},
      traces: traces
    }
  end

  # No trace may come near another, or near the pad another one ends in.
  defp apart?(traces, pitch, width) do
    margin = pitch * 0.6
    step = max(pitch / 3, width / 300)

    pairs = for {one, i} <- Enum.with_index(traces), {two, j} <- Enum.with_index(traces), i < j, do: {one, two}

    Enum.all?(pairs, fn {one, two} ->
      last = min(one.x, two.x) + margin
      Enum.all?(0..ceil(last / step), fn n -> two |> y_at(n * step) |> Kernel.-(y_at(one, n * step)) >= margin end)
    end)
  end

  defp y_at(%{points: [{_, y} | _] = points}, x) do
    points
    |> Enum.zip(tl(points))
    |> Enum.reduce(y, fn {{x0, y0}, {x1, y1}}, y ->
      cond do
        x >= x1 -> y1
        x > x0 -> y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        true -> y
      end
    end)
  end

  defp trace(index, count, y, pitch, chip, finish, bends) do
    {points, x, y} =
      Enum.reduce_while(bends, {[{chip - 5, y}], chip, y}, fn {at, lanes}, {points, x, y} ->
        order = if lanes > 0, do: count - 1 - index, else: index
        bend = at + order * pitch * @stagger
        shift = lanes * pitch
        landing = bend + abs(shift)

        # A section that ends before the bend, or inside it, stays on its lane.
        if finish > landing + 4 do
          {:cont, {[{landing, y + shift}, {bend, y} | points], landing, y + shift}}
        else
          {:halt, {points, x, y}}
        end
      end)

    finish = max(finish, x + 4)
    points = Enum.reverse([{finish, y} | points])
    [{x0, y0} | rest] = points
    path = "M#{n(x0)} #{n(y0)}" <> Enum.map_join(rest, "", fn {px, py} -> "L#{n(px)} #{n(py)}" end)
    %{path: path, points: points, x: finish, y: y}
  end

  @doc "The circuit as SVG elements, for the page and for the share card."
  @spec svg(t(), number()) :: String.t()
  def svg(circuit, pad) do
    %{chip: chip, traces: traces} = circuit

    lines =
      Enum.map_join(traces, "", fn trace ->
        ~s(<path class="trace" pathLength="1" d="#{trace.path}"/>) <>
          ~s(<circle class="pad" cx="#{n(trace.x)}" cy="#{n(trace.y)}" r="#{pad}"/>)
      end)

    ~s(<rect class="chip" x="#{n(chip.x)}" y="#{n(chip.y)}" width="#{n(chip.width)}" height="#{n(chip.height)}"/>) <> lines
  end

  @doc "The trace of the longest section: the one a signal runs along."
  @spec longest(t()) :: trace()
  def longest(circuit), do: Enum.max_by(circuit.traces, & &1.share)

  defp n(value), do: value |> Kernel./(1) |> Float.round(1) |> to_string()
end
