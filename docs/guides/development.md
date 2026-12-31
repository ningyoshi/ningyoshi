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

The runtime has one test-only dependency, Hering 0.1.0, with no transitive
dependencies. Its version is locked in `mix.lock`; commit changes to that file
when dependencies change. Hering provides the source-level coverage report and
HTML report described under [Coverage](#coverage).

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

The runtime uses [Hering](https://github.com/chr1st0ph3rGG/hering) 0.1.0 as a
test-only dependency for source-level coverage. Run the suite with coverage:

```sh
MIX_ENV=test mix hering
```

`mix hering` runs the ExUnit suite twice in isolated BEAM processes: an
unmodified `mix test --cover` reference run supplies Erlang `:cover` line
counters, and an instrumented worker measures statement, function-clause,
branch, and condition sites. It writes `cover/hering.json` only when both runs
have the same test results and source manifest, and it covers the whole
project including uncalled functions. Standalone Hering runs currently require
Linux because the publication lock uses abstract Unix domain sockets.

Render the standalone HTML report from the existing JSON without rerunning the
tests:

```sh
MIX_ENV=test mix hering.html
```

The HTML report is written to `cover/hering.html`. It includes the source text;
verify its scope before sharing it.

Hering is test-only and is not included in production releases. No numerical
coverage threshold is enforced during bootstrap: `mix hering` publishes a
report and exits 0 without a gate. `mix hering.gate` with an explicit policy is
available for gating; strict gates require complete evidence for thresholded
metrics. Test failures still return a non-zero exit status. The native
`mix test --cover` remains line-only via OTP `:cover` and does not use Hering.

Provisional future targets are 80% overall line coverage, 90% for new and
modified code, and comprehensive behavioral coverage for critical domain
logic. These targets must not encourage trivial tests or redundant integration
tests.

### What the coverage measures

The line metric comes from the separate unmodified `:cover` reference run.
Statement, function-clause, branch, and condition metrics come from Hering's
source-AST instrumentation with observed hit counts and outcomes. Each metric
has a completeness status (`complete`, `incomplete`, or `unknown`); sites
Hering cannot instrument are listed in `unsupported` instead of being counted
as untested. Line hits alone cannot establish branch, condition, or operand
coverage, nor that assertions exist or check the behavior correctly.

Current Hering 0.1.0 limitations observed on the runtime project:

- Guard expressions and `with/1` decisions are reported as unsupported, not
  instrumented.
- A module with a top-level `use` macro (`use Application`, `use GenServer`,
  and similar) is treated as having an uncertain lexical scope after the macro
  expansion; later branch and condition sites are reported as unsupported.
- The OTP application callback process runs in a long-lived process that
  records hits at application start. Hering keeps reporting it as an active
  writer at finalization, so the current report marks `statement`, `function`,
  `branch`, and `condition` as `incomplete` while `line` is `complete`.

Because of these limits, the report is diagnostic evidence, not proof that
every executable site was found or that tests assert the behavior. Do not
describe line-only data as branch coverage.

### CI

CI runs the same formatting, compilation, and tests in `apps/runtime/`. The
coverage step runs `MIX_ENV=test mix hering --warnings-as-errors`, then
`MIX_ENV=test mix hering.html` renders the HTML report. The
`runtime-coverage` artifact publishes `apps/runtime/cover/` (`hering.json` and
`hering.html`) with `if-no-files-found: error`; there is no external coverage
service upload. On successful CI, the Coverage Pages workflow publishes the
HTML report and Shields badge payloads for `main` and eligible PRs on GitHub
Pages; see [browser coverage previews](../COVERAGE_PREVIEWS.md) for the
publishing rules, badge semantics, and setup.
