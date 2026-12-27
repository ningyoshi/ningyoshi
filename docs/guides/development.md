# Development

## Required toolchain

The repository pins its toolchain in [`.tool-versions`](../../.tool-versions):

- Erlang/OTP `28.5`
- Elixir `1.20.5`

Install the versions with a version manager that reads `.tool-versions`, such
as [mise](https://mise.jdx.dev/) or [asdf](https://asdf-vm.com/), from the
repository root:

```sh
mise install
# or
asdf install
```

GitHub Actions installs the same versions from `.tool-versions` with
[`erlef/setup-beam`](https://github.com/erlef/setup-beam).

## Runtime project

The Mix project lives in [`apps/runtime/`](../../apps/runtime/). Run all Mix
commands from that directory.

```sh
cd apps/runtime
```

The repository root is not a Mix project. Each component owns its own
`mix.exs`, source code, tests, and dependencies.

Fetch dependencies:

```sh
mix deps.get
```

The runtime currently has no dependencies, so this validates the project
configuration without fetching packages. When dependencies are introduced,
commit the generated `mix.lock`.

## Running the application

Start the OTP application:

```sh
mix run
```

The initial supervision tree is empty, so `mix run` starts the application,
prints nothing, and exits. Use `iex -S mix` for an interactive shell with the
application started, or `mix run --no-halt` to keep the BEAM running.

## Formatting and compilation

Format the project, or check formatting without writing changes:

```sh
mix format
mix format --check-formatted
```

Compile with warnings treated as errors:

```sh
mix compile --warnings-as-errors
```

## Tests

ExUnit is the test framework. Tests live in `test/` and are started by
`test/test_helper.exs`.

Run the complete suite:

```sh
mix test
```

Run a test file, a single test at a line number, or tests with a tag:

```sh
mix test test/ningyoshi/application_test.exs
mix test test/ningyoshi/application_test.exs:7
mix test --only otp_application
```

The application lifecycle test is tagged `otp_application` and runs
synchronously because it stops and restarts the OTP application.

ExUnit randomizes test order by default and prints the seed used. Repeat a
specific order with `--seed`; use `--seed 0` to disable randomization:

```sh
mix test --seed 12345
mix test --seed 12345 --trace
```

A failing test exits with a non-zero status. Add `--warnings-as-errors` to
treat warnings from loading test files as errors as well.

## Coverage

Generate a coverage report:

```sh
mix test --cover
```

The report is written to `apps/runtime/cover/`, with one HTML file per
measured module, and a percentage summary is printed for each module and for
the project. The project configures a coverage summary threshold of `0`, so
coverage percentages do not fail the build during bootstrap; test failures
still return a non-zero exit status.

Mix's built-in coverage uses Erlang's `:cover` to measure executable line
coverage. It reports line coverage only, not branch, condition, or expression
coverage, and it does not prove that behavior is asserted. Modules with no
executable lines can still appear in the summary.

No numerical coverage threshold is enforced during bootstrap. Provisional
future targets are 80% overall line coverage, 90% for new and modified code,
and comprehensive behavioral coverage for critical domain logic. These
targets must not encourage trivial tests or redundant integration tests.

CI runs the same formatting, compilation, and test-with-coverage checks in
`apps/runtime/` and publishes `apps/runtime/cover/` as the
`runtime-coverage` artifact.
