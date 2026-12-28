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

The runtime has one test-only dependency, ExCoveralls, which powers the
coverage export described below. Its transitive dependencies are locked in
`mix.lock`; commit changes to that file when dependencies change.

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

Generate the machine-readable coverage report and the HTML report:

```sh
mix coveralls.json --subdir apps/runtime/
mix test.coverage
```

`mix coveralls.json` runs ExUnit once with ExCoveralls 0.18.5. It writes
`cover/runtime.json` (the Codecov report) and `cover/runtime.coverdata`. The
`--subdir apps/runtime/` option prefixes the paths in the JSON report so they
resolve from the repository root. `mix test.coverage` builds the HTML report
in `cover/` from the exported `.coverdata` without running the tests again.

The project configures a summary threshold of `0`, and ExCoveralls' default
`minimum_coverage` is `0`, so coverage percentages do not fail local runs or CI
during bootstrap; test failures still return a non-zero exit status. The
repository's `codecov.yml` marks the Codecov project and patch status checks as
informational, so they do not gate merges.

### What the coverage measures

ExCoveralls wraps Erlang's `:cover` and reports executable line coverage only.
The pinned Elixir 1.20.5/OTP 28.5 toolchain does not provide branch, condition,
expression, or partial-line coverage, and the available exporters do not
invent it:

- `:cover` records a hit count per executable line, with no branch data.
- ExCoveralls JSON contains integer or `null` line counts only; its Cobertura
  output reports `branch="False"` with zero branches, and its LCOV output has
  no `BRDA` records.
- A line hit count is not evidence that all branches or operands ran. A
  one-line decision with only one branch exercised is reported as covered, and
  a short-circuit expression is reported as covered even when the right operand
  never executes. Coverage is execution evidence, not proof of assertions.

Do not relabel line coverage as branch coverage or expect Codecov to show
partial line coverage from this report. Codecov displays partial lines only
when a report contains genuine branch/partial data.

No numerical coverage threshold is enforced during bootstrap. Provisional
future targets are 80% overall line coverage, 90% for new and modified code,
and comprehensive behavioral coverage for critical domain logic. These
targets must not encourage trivial tests or redundant integration tests.

### CI and Codecov

CI runs the same formatting, compilation, and test-with-coverage checks in
`apps/runtime/`. The coverage step runs
`mix coveralls.json --subdir apps/runtime/ --warnings-as-errors`, builds the
HTML report with `mix test.coverage`, publishes `apps/runtime/cover/` (JSON,
`.coverdata`, and HTML) as the `runtime-coverage` artifact, and uploads
`apps/runtime/cover/runtime.json` to Codecov with
`codecov/codecov-action@v7.2.0` for pull requests and pushes to `main`.

The upload uses GitHub OIDC (`use_oidc: true`), with job permissions limited to
`contents: read` and `id-token: write`; no long-lived `CODECOV_TOKEN` secret is
used for same-repository runs. Fork pull requests do not receive OIDC tokens or
repository secrets; the action detects forks and performs the supported
tokenless upload for public repositories using the prefixed fork branch,
without running untrusted fork code with privileged credentials. The upload
step sets `fail_ci_if_error: true`, so a missing or failed upload fails the CI
job instead of being reported as successful.

### Codecov onboarding and verification

Coverage uploads use GitHub OIDC and require no `CODECOV_TOKEN` secret. A
maintainer with repository admin access should install and authorize the
Codecov GitHub App for `ningyoshi/ningyoshi` at
<https://github.com/apps/codecov/installations/new> so Codecov can post project
and patch status checks and pull request comments on GitHub. Confirm the
repository is active at
[`codecov.io/gh/ningyoshi/ningyoshi`](https://app.codecov.io/gh/ningyoshi/ningyoshi);
an accepted OIDC upload updates it. Without the GitHub App, uploads and
Codecov's web/API reports are still available, but GitHub pull requests show no
Codecov checks or comments. A failed or missing upload fails the CI job
because the step sets `fail_ci_if_error: true`.

After onboarding, verify the integration by checking that:

1. The CI workflow's Codecov step succeeds for the exact commit SHA and the
   Codecov report is associated with that commit.
2. Codecov shows the runtime files with paths relative to the repository root
   (`apps/runtime/lib/...`), along with project coverage and, for changes that
   touch runtime source lines, patch coverage.
3. Project and patch status checks or PR comments appear once the GitHub App
   is installed. The line-only limitation means partial lines are not expected
   to appear.
