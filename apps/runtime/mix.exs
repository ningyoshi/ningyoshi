defmodule Ningyoshi.MixProject do
  use Mix.Project

  def project do
    [
      app: :ningyoshi,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      test_coverage: [
        tool: ExCoveralls,
        export: "runtime",
        summary: [threshold: 0]
      ],
      deps: deps()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger],
      mod: {Ningyoshi.Application, []}
    ]
  end

  def cli do
    [
      preferred_envs: [
        coveralls: :test,
        "coveralls.html": :test,
        "coveralls.json": :test
      ]
    ]
  end

  defp deps do
    [
      {:excoveralls, "~> 0.18.5", only: :test}
    ]
  end
end
