# ADR 0002: Adopt Elixir as the runtime implementation language

## Context

Ningyōshi's product vision and BEAM architecture do not depend on a specific
BEAM source language. The initial bootstrap selected Gleam and was proposed in
[PR #4](https://github.com/ningyoshi/ningyoshi/pull/4) for the Gleam bootstrap. That
pull request was closed without merging when the maintainer changed the
implementation language.

The runtime needs mature OTP integration, established development tooling,
built-in testing and coverage support, and access to a broad library ecosystem.
Elixir provides Mix, ExUnit, native line coverage through `mix test --cover`,
and direct OTP integration without additional testing or coverage
dependencies. The maintainer selected Elixir for the runtime implementation.

The product vision, BEAM architecture, component-oriented monorepo strategy,
development harness, and AGPL-3.0 license remain unchanged.

## Decision

Implement the Ningyōshi runtime in Elixir on the BEAM using Mix, OTP, and
ExUnit. Keep the runtime as an independent Mix application in
[`apps/runtime/`](../../apps/runtime/). Pin the Elixir and Erlang/OTP
toolchain versions in the root [`.tool-versions`](../../.tool-versions) and
run Mix commands from the owning component directory.

Use Mix's native formatter, compiler warnings-as-errors, ExUnit, and coverage
tooling before introducing development dependencies. Do not create a root Mix
project or umbrella project. Component boundaries and file placement remain as
defined in [ADR 0001](0001-monorepo-layout.md) and the
[repository layout](../REPOSITORY_LAYOUT.md).

The prior Gleam bootstrap and task [issue #9](https://github.com/ningyoshi/ningyoshi/issues/9)
are preserved as historical records and superseded by this decision and
[issue #10](https://github.com/ningyoshi/ningyoshi/issues/10).

## Consequences

- Active documentation, contributor instructions, backlog requirements, and
  CI use Elixir, Mix, ExUnit, and OTP terminology.
- The runtime project uses `mix.exs`, `lib/`, and `test/`; `mix.lock` is
  committed when dependencies are introduced.
- Mix supplies formatting, compilation, testing, seeding, selection, and line
  coverage without custom infrastructure or external coverage services.
- Shared toolchain configuration stays at the repository root while runtime
  configuration, source code, tests, and dependencies stay with the component.
- The language change does not alter product scope, the BEAM architecture, or
  authorize speculative runtime processes or product functionality.
- References to Gleam in historical ADR and superseded task records describe
  prior decisions rather than the current implementation.
