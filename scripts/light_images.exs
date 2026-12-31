#!/usr/bin/env elixir

# Makes the light copy of every post image that lacks one: an MP4 for a GIF, a WebP
# for a PNG. The site serves the copy by itself (see Blog.Media); the post keeps
# naming the original. Needs ffmpeg and cwebp: `brew install ffmpeg webp`.
#
#     elixir scripts/light_images.exs

defmodule LightImages do
  @dir Path.expand("../priv/static/images", __DIR__)

  def run do
    (Path.wildcard(@dir <> "/img*.gif") ++ Path.wildcard(@dir <> "/img*.png"))
    |> Enum.map(&{&1, target(&1)})
    |> Enum.reject(fn {_, to} -> File.exists?(to) end)
    |> Task.async_stream(fn {from, to} -> convert(from, to) end, max_concurrency: 4, timeout: :infinity)
    |> Stream.run()
  end

  defp target(from), do: Path.rootname(from) <> if(Path.extname(from) == ".gif", do: ".mp4", else: ".webp")

  defp convert(from, to) do
    {_, 0} = command(from, to)

    if File.stat!(to).size < File.stat!(from).size do
      IO.puts("#{Path.basename(from)} #{kb(from)} -> #{Path.basename(to)} #{kb(to)}")
    else
      File.rm!(to)
      IO.puts("#{Path.basename(from)} is already the lighter one")
    end
  end

  defp command(from, to) do
    if Path.extname(from) == ".gif" do
      even = "scale=trunc(iw/2)*2:trunc(ih/2)*2"
      args = ~w(-loglevel error -y -threads 2 -i #{from} -movflags +faststart -an -c:v libx264 -preset slow -crf 26)
      System.cmd("ffmpeg", args ++ ["-pix_fmt", "yuv420p", "-vf", even, to])
    else
      System.cmd("cwebp", ~w(-quiet -lossless -m 6 #{from} -o #{to}))
    end
  end

  defp kb(file), do: "#{div(File.stat!(file).size, 1024)} KB"
end

LightImages.run()
