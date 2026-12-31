defmodule Blog.CircuitTest do
  use ExUnit.Case, async: true

  alias Blog.Circuit

  defp points(path), do: Regex.scan(~r/(-?[\d.]+) (-?[\d.]+)/, path) |> Enum.map(fn [_, x, y] -> {String.to_float(x), String.to_float(y)} end)

  test "draws one trace per section, the longest section the longest" do
    circuit = Circuit.layout("2024-01-15_test_post", [100, 900, 300], 600, 160)

    assert [short, long, middle] = circuit.traces
    assert short.x < middle.x and middle.x < long.x
    assert Circuit.longest(circuit) == long
  end

  test "is the same every time, and different for another post" do
    draw = fn slug -> slug |> Circuit.layout([5, 9, 2, 7], 600, 160) |> Circuit.svg(3) end

    assert draw.("one") == draw.("one")
    refute draw.("one") == draw.("two")
  end

  test "stays inside its box, whatever the slug and however many sections" do
    for slug <- 1..200, count <- [0, 1, 4, 10, 25] do
      sections = Enum.map(1..count//1, &(rem(&1 * slug, 17) + 1))
      circuit = Circuit.layout("post-#{slug}", sections, 210, 76)

      for %{path: path} <- circuit.traces, {x, y} <- points(path) do
        assert x >= 0 and x <= 210 and y >= 0 and y <= 76, "#{slug}/#{count}: #{path}"
      end
    end
  end
end
