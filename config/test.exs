import Config

config :blog, BlogWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "ljEslM5fxL4Vj9gkljtfuIUvoRywW6Tms8ZpnJEU8Pt0VWjAGgzpxxGadPvthoOs",
  server: false

config :blog, :github_token, "test-token"
config :blog, :skip_warmup, true
config :blog, :posts_wait, 0

# One for each part of a split run (`mix test --partitions`), and none of them the local counts.
config :blog, :statistics_path, Path.join(System.tmp_dir!(), "blog_test#{System.get_env("MIX_TEST_PARTITION")}/")

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime
