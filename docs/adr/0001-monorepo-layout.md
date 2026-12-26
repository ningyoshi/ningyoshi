# ADR 0001: Start with a component-oriented monorepo

## Context

Ningyōshi is intended to support a native runtime, independently developed
extensions, public protocol contracts, and potentially additional applications
and SDKs. These are known product directions even though the first working
version requires only one Gleam package.

Starting with a root package and moving it later would change source paths,
CI working directories, documentation, and development harness assumptions.

## Decision

Use a monorepo from the beginning. Place the initial Gleam runtime in
`apps/runtime/`, with its own package manifest, dependency lockfile, source,
and tests. Reserve the repository root for shared project configuration,
documentation, and development tooling.

Follow the [repository layout](../REPOSITORY_LAYOUT.md) for placement of
future components. Do not add unused packages or empty directory skeletons.
External plugins remain independently installable; repository co-location
is not a runtime dependency.

## Consequences

- The runtime's package path is stable as new components are introduced.
- Build, format, and test commands run in the owning component directory.
- Repository-wide CI must select the affected components explicitly.
- Additional components have independent dependency configuration, and
  shared packages are introduced only when justified by actual reuse or
  deployment boundaries.
- This decision defines file placement, not the internal runtime architecture.

## Subsequent decision

[ADR 0002](0002-adopt-elixir.md) later replaced Gleam with Elixir as the runtime
implementation language. The component-oriented monorepo decision and file
placement rules above remain in effect; references to Gleam record the
historical context of this decision.
