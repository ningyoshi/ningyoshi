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

The runtime has one test-only dependency, ExCoveralls, which exports the
machine-readable coverage report described below. Its transitive dependency
is locked in `mix.lock`; commit changes to that file when dependencies change.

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

Generate the Codecov JSON report, exported coverage counters, and the HTML
report:

```sh
mix coveralls.json --subdir apps/runtime/
mix test.coverage
```

`mix coveralls.json` runs the test suite once with ExCoveralls 0.18.5 and
writes `cover/runtime.json` (the Codecov report) and `cover/runtime.coverdata`.
The `--subdir apps/runtime/` option prefixes the paths in the JSON report so
they resolve from the repository root. `mix test.coverage` builds the HTML
report in `cover/` from the exported `.coverdata` without running the tests
again.

The project configures a coverage summary threshold of `0`, and ExCoveralls'
default `minimum_coverage` is `0`, so coverage percentages do not fail local
runs or CI during bootstrap; test failures still return a non-zero exit status.
The repository's `codecov.yml` marks the Codecov project and patch status
checks as informational, so they do not gate merges.

### What the coverage measures

ExCoveralls wraps Erlang's `:cover` and reports executable-line coverage only.
The pinned Elixir 1.20.5/OTP 28.5 toolchain does not provide branch, condition,
expression, or partial-line coverage, and the available exporters do not
invent it:

- Erlang `:cover` records a hit count per executable line, with no branch data.
- OTP native coverage modes are `function`, `function_counters`, `line`, and
  `line_counters`; the OTP 28 `line_coverage` compiler option instruments
  executable lines for `code:get_coverage/2`, not branches.
- ExCoveralls JSON contains integer or `null` line counts only; its Cobertura
  output reports `branch="False"` with zero branches, and its LCOV output has
  no `BRDA` records.
- A line hit count is not evidence that all branches or operands ran. A
  one-line decision with only one branch exercised is reported as covered, and
  a short-circuit expression is reported as covered even when the right operand
  never executes. Coverage is execution evidence, not proof of assertions.

Do not relabel line coverage as branch coverage or expect Codecov to show
partial line coverage from this report. Codecov displays partial lines only
when a report contains genuine branch or partial data.

No numerical coverage threshold is enforced during bootstrap. Provisional
future targets are 80% overall line coverage, 90% for new and modified code,
and comprehensive behavioral coverage for critical domain logic. These
targets must not encourage trivial tests or redundant integration tests.

### CI and Codecov

CI runs the same formatting, compilation, and coverage checks in
`apps/runtime/`. The coverage step runs
`mix coveralls.json --subdir apps/runtime/ --warnings-as-errors`, builds the
HTML report with `mix test.coverage`, publishes `apps/runtime/cover/` (JSON,
`.coverdata`, and HTML) as the `runtime-coverage` artifact, and uploads
`apps/runtime/cover/runtime.json` to Codecov with
`codecov/codecov-action@v7.2.0` for pull requests and pushes to `main`.

The upload uses GitHub OIDC (`use_oidc: true`), with job permissions limited to
`contents: read` and `id-token: write`; no long-lived `CODECOV_TOKEN` secret is
used for same-repository runs. Fork pull requests do not receive OIDC tokens or
repository secrets: the action detects forks and performs the supported
tokenless upload for public repositories using the prefixed fork branch label,
without running untrusted fork code with privileged credentials.
`fail_ci_if_error: true` makes a missing or failed upload fail the CI job
instead of being reported as successful.

### Codecov onboarding and verification

Coverage uploads use GitHub OIDC and need no `CODECOV_TOKEN` secret. The
repository is active on Codecov at
[`codecov.io/gh/ningyoshi/ningyoshi`](https://app.codecov.io/gh/ningyoshi/ningyoshi).
A maintainer with repository admin access should install and authorize the
[Codecov GitHub App](https://github.com/apps/codecov/installations/new) for
`ningyoshi/ningyoshi` so Codecov can post project and patch status checks and
pull request comments on GitHub. Without the app, uploads and Codecov's
web/API reports still work, but GitHub pull requests show no Codecov checks or
comments. Installing the GitHub App is a separate maintainer onboarding step.

To verify an upload for an exact revision, take the PR head commit SHA and
check that the CI workflow's Codecov step succeeds, then inspect the Codecov
report for that commit (the public API is
`https://api.codecov.io/api/v2/github/ningyoshi/repos/ningyoshi/commits/<sha>/`
and `.../commits/<sha>/uploads/`). Confirm that:

1. The report is associated with the exact commit SHA and the upload belongs to
   the matching CI run.
2. Source paths resolve relative to the repository root
   (`apps/runtime/lib/...`), and project coverage is visible.
3. Patch coverage is visible when the change touches runtime source lines; a
   pull request that changes no runtime source lines can legitimately have
   `patch: null`.
4. Partial lines are not shown because the report is line-only. The totals
   report zero branches and zero partials.
5. A missing or failed upload makes the Codecov step fail because
   `fail_ci_if_error: true`; missing GitHub status checks or PR comments
   indicate that the Codecov GitHub App is not installed or authorized.
