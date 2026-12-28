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

The runtime has one test-only dependency, ExCoveralls 0.18.5. It requires
Jason 1.4.5 as its only resolved transitive dependency. Both versions are
locked in `mix.lock`; commit changes to that file when dependencies change.
ExCoveralls provides the Codecov JSON exporter and coverage-counter export
described under [Coverage](#coverage).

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

Generate the machine-readable coverage report and exported coverage counters
from one test run:

```sh
mix coveralls.json --subdir apps/runtime/
```

`mix coveralls.json` runs the runtime test suite once with ExCoveralls 0.18.5
and writes `cover/runtime.json` (the Codecov report) and
`cover/runtime.coverdata`. The `--subdir apps/runtime/` option prefixes source
paths so they resolve from the repository root (`apps/runtime/lib/...`).

Build the HTML report from the exported counters without rerunning the tests:

```sh
mix test.coverage
```

This writes one HTML file per measured module to `apps/runtime/cover/`.

ExCoveralls is a test-only dependency: it is not included in production
releases. It emits the Codecov JSON directly and exports the counters used by
`mix test.coverage`, so the suite runs once. The project configures the
coverage summary threshold to `0`, and ExCoveralls' default
`minimum_coverage` is `0`, so coverage percentages do not fail local runs or
CI during bootstrap; test failures still return a non-zero exit status.
`codecov.yml` marks the Codecov project and patch statuses as informational,
so they do not gate merges or change thresholds.

### What the coverage measures

ExCoveralls wraps Erlang's `:cover`, which records a hit count per executable
*line*. `mix help test.coverage` describes the same line-only model: branch,
condition, expression, operand, and partial-line coverage are not measured. A
line hit is execution evidence, not proof that every branch or operand ran or
that assertions check the behavior.

- Blank lines, comments, standalone literals, and non-executable patterns are
  not tracked. Modules with no executable lines can still appear in reports
  with zero relevant lines.
- `cover/runtime.json` contains only `name`, `source`, and `coverage` per file;
  coverage entries are integer line hits or `null`, with no branch fields.
- Cobertura output reports `branch-rate="0.0"`, `branches-valid="0"`, and
  `branch="False"` on each line. LCOV output has `DA`, `LF`, and `LH` records
  and no `BRDA` branch records.
- A probe fixture on the pinned Elixir 1.20.5 / Erlang/OTP 28.5 toolchain
  showed an `if` condition line with a line hit count but no branch records,
  and a `left || right_fun.()` line reported as covered even though the right
  operand never executed.

Do not describe this data as branch coverage, and do not expect Codecov
partial-line indicators: Codecov shows partial lines only when the input
report contains genuine branch or partial data.

No numerical coverage threshold is enforced during bootstrap. Provisional
future targets are 80% overall line coverage, 90% for new and modified code,
and comprehensive behavioral coverage for critical domain logic. These
targets must not encourage trivial tests or redundant integration tests.

### Known dependency compiler warnings

On the pinned toolchain, a clean `MIX_ENV=test mix compile` (and the first
coverage run) emits upstream warnings while compiling ExCoveralls 0.18.5:

- unused `require EEx` and `require ExCoveralls.Html.Safe` in
  `lib/excoveralls/html/view.ex`;
- unreachable wildcard clauses in `lib/excoveralls/semaphore.ex`,
  `lib/excoveralls/gitlab.ex`, and `lib/excoveralls/circle.ex`;
- an undefined `CAStore.file_path/0` reference in
  `lib/excoveralls/poster.ex` because the optional `castore` dependency is not
  installed.

These come from CI-posting and HTML-template code not used by the JSON export.
ExCoveralls 0.18.5 is the latest Hex release; the project still compiles
cleanly under `--warnings-as-errors`. The optional `castore` dependency is not
added solely to silence the warning.

### CI and Codecov

CI runs the same formatting, compilation, and coverage checks in
`apps/runtime/`. The coverage step runs
`mix coveralls.json --subdir apps/runtime/ --warnings-as-errors`, then
`mix test.coverage` builds the HTML report from the exported counters without
rerunning tests. The `runtime-coverage` artifact publishes
`apps/runtime/cover/` (JSON, `.coverdata`, and HTML) with
`if-no-files-found: error`.

The workflow uploads `apps/runtime/cover/runtime.json` with the official
[`codecov/codecov-action@v7.2.0`](https://github.com/codecov/codecov-action)
for pull requests and pushes to `main`, using `use_oidc: true`,
`disable_search: true`, and `fail_ci_if_error: true`. The upload uses GitHub
OIDC through `id-token: write`; no long-lived `CODECOV_TOKEN` secret is stored.
The job's permissions are limited to `contents: read` and `id-token: write`.
An upload error fails the job because of `fail_ci_if_error: true`.

On a pull request from a fork, the action detects that the PR head repository
differs from this repository and does not request an OIDC token. It falls
through to Codecov's public-repository tokenless fork upload and sets the
branch to the PR head label (`owner:branch`). This behavior is verified from
the pinned action's `action.yml`; it cannot be exercised from a same-repository
branch.

### Codecov onboarding and verification

If the app is not yet installed and authorized, a maintainer with repository
admin access must install and authorize the
[Codecov GitHub App](https://github.com/apps/codecov/installations/new) for
`ningyoshi/ningyoshi` and ensure the repository is active on
[Codecov](https://app.codecov.io/gh/ningyoshi/ningyoshi). Codecov posts
GitHub status checks and pull request comments only when the app is installed
and authorized; Codecov reports and the API endpoints below are useful
independently of those GitHub checks.

To verify an upload for an exact revision, use the PR head commit SHA:

```sh
sha=$(git rev-parse HEAD)
curl -s "https://api.codecov.io/api/v2/github/ningyoshi/repos/ningyoshi/commits/$sha/"
curl -s "https://api.codecov.io/api/v2/github/ningyoshi/repos/ningyoshi/commits/$sha/uploads/"
curl -s "https://api.codecov.io/api/v2/github/ningyoshi/repos/ningyoshi/pulls/<pr>/"
```

Confirm that the commit report is complete, the upload's `build_url` matches
the CI run URL, and file paths start with `apps/runtime/lib/`. Project
coverage appears in the commit and PR reports. Patch coverage applies only to
changes touching measured runtime source lines; a configuration-only or
documentation-only PR has no applicable patch lines. The first upload from
`main` after merge creates the baseline for later PR comparisons.
