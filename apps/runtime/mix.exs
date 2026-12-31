defmodule Ningyoshi.MixProject do
  use Mix.Project

  def project do
    [
      app: :ningyoshi,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      test_coverage: [summary: [threshold: 0]],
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

  defp deps do
    [
      {:hering, "~> 0.1.0", only: :test, runtime: false}
    ]
  end
end
