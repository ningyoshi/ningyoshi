# Repository layout

This document defines where project artifacts belong. It distinguishes the
initial monorepo layout from directories reserved for later growth.
Create a directory when it has a concrete purpose and contents.

## Initial layout

The development harness and the product share a monorepo. The native
runtime is the first independent Mix project, located at `apps/runtime/`.
The repository root is not an Elixir or Mix project. See
[ADR 0001](adr/0001-monorepo-layout.md) for the monorepo rationale and
[ADR 0002](adr/0002-adopt-elixir.md) for the implementation language decision.

```text
ningyoshi/
├── AGENTS.md
├── README.md
├── LICENSE
├── .tool-versions
├── .gitignore
├── apps/
│   └── runtime/
│       ├── mix.exs
│       ├── .formatter.exs
│       ├── lib/
│       │   ├── ningyoshi.ex
│       │   └── ningyoshi/
│       │       └── application.ex
│       └── test/
│           ├── test_helper.exs
│           └── ningyoshi/
│               └── application_test.exs
├── .github/
│   ├── ISSUE_TEMPLATE/
│   │   ├── bug.md
│   │   ├── documentation.md
│   │   ├── feature.md
│   │   └── task.md
│   └── workflows/
│       └── ci.yml
├── .harness/
│   ├── roles/
│   ├── workflows/
│   ├── templates/
│   └── README.md
└── docs/
    ├── VISION.md
    ├── REPOSITORY_LAYOUT.md
    ├── adr/
    │   ├── 0001-monorepo-layout.md
    │   ├── 0002-adopt-elixir.md
    │   └── 0003-run-centric-orchestration.md
    └── guides/
        └── development.md
```

The Elixir bootstrap introduces the project files and code directories under
`apps/runtime/`. This document does not create them or prescribe the final
runtime architecture. Run component-specific Mix commands from that
component's directory (for the runtime, `apps/runtime/`).

## Source code and tests

The following source and test paths are relative to `apps/runtime/`.
Other Elixir components follow the same project-local conventions.

| Location | Responsibility |
| --- | --- |
| `mix.exs` | Component project metadata, toolchain requirement, dependencies, and OTP application configuration. |
| `mix.lock` | Resolved dependency versions once dependencies are introduced. Commit this file. |
| `.formatter.exs` | Component formatter inputs and options. |
| `lib/ningyoshi.ex` | Application entry module and composition of the runtime. |
| `lib/ningyoshi/application.ex` | OTP application callback and root supervisor. |
| `lib/ningyoshi/<capability>.ex` | Feature modules and their public functions and types. |
| `lib/ningyoshi/<capability>/` | Related modules when a capability needs subdivision. |
| `test/test_helper.exs` | ExUnit startup. |
| `test/` | Unit tests and necessary integration tests for the component. |
| `test/ningyoshi/` | Tests organized by the corresponding source capability. |
| `test/integration/` | Cross-component tests, when needed. |
| `test/support/` | Test-only helpers, fakes, and fixtures, when shared. |

Keep implementation-specific types and helpers close to the module that
owns them. Name modules for responsibilities rather than generic categories
such as `utils` or `helpers`. Keep the entry module small.

Prefer unit tests for logic and state transitions. Integration tests exercise
real boundaries that cannot be verified adequately in isolation. Follow
the testing policy in [AGENTS.md](../AGENTS.md). ExUnit provides test
discovery, selective execution, seeded ordering, and native assertions;
development commands are documented in
[the development guide](guides/development.md).

Keep project configuration and dependency manifests within their owning
component. Keep shared development toolchain pins, repository-level
configuration, and any common developer command entry point at the root.
Repository CI, release, and other GitHub automation live under
`.github/workflows/` and run relevant checks in each component directory.
Keep generated build, dependency, and coverage outputs (such as `_build/`,
`deps/`, and `cover/` directories), local environment secrets, caches, session
transcripts, and runtime state out of version control. Do not ignore
dependency lockfiles such as `mix.lock`.

## Project knowledge

| Location | Responsibility |
| --- | --- |
| `README.md` | Public project introduction, status, and entry points. |
| `AGENTS.md` | Global contributor and coding-agent instructions. |
| `docs/VISION.md` | Product goals, principles, and scope. |
| `docs/REPOSITORY_LAYOUT.md` | Repository placement rules. |
| `docs/architecture/` | Current system design, module boundaries, and dependency directions. |
| `docs/adr/` | Architecture Decision Records explaining significant decisions and their rationale. |
| `docs/specifications/` | Required behavior, constraints, and acceptance criteria for a capability. |
| `docs/guides/` | How-to documentation for users, operators, and contributors. |

Record a decision once in its ADR and link to it from the affected
architecture document or specification. Update current architecture documents
when implementation changes them. Keep historical ADRs and note when
a subsequent decision supersedes them.

Add directory-specific `AGENTS.md` files when a component has concrete
instructions that do not apply to the rest of the repository. Do not copy
global rules into each directory.

## Development harness

`.harness/` contains the instructions and definitions used to develop
Ningyōshi during bootstrap. It is not the product's runtime configuration.

| Location | Responsibility |
| --- | --- |
| `.harness/README.md` | How to run the development harness manually. |
| `.harness/roles/` | Role-specific responsibilities and outputs. |
| `.harness/workflows/` | Development workflow definitions and transitions. |
| `.harness/templates/` | Review and handoff templates for use in issues and PRs. |
| `.github/ISSUE_TEMPLATE/` | GitHub issue templates for development work items. |
| `.harness/skills/<name>/SKILL.md` | Reusable development skills with focused instructions, when needed. |
| `.harness/checks/` | Harness-specific executable verification checks, when needed. |

Follow [the harness instructions](../.harness/README.md) for role
assignments, evidence, and task status. Keep individual work items in
[GitHub Issues](https://github.com/ningyoshi/ningyoshi/issues), not in the repository.
Specifications and architecture decisions remain in version control.
Keep reusable skills separate from one-off task instructions.

GitHub Actions definitions belong under `.github/workflows/`, CI helper
scripts that are not component code live under `.github/scripts/`, development
agent workflows under `.harness/workflows/`, and example user-configurable
runtime workflows under `examples/`.

## Monorepo component boundaries

These locations are the extension points for the monorepo. Only the runtime
application is required for the initial bootstrap. Introduce other components
when they have a concrete purpose.

| Location | Responsibility |
| --- | --- |
| `apps/<name>/` | Independently built or deployed applications, starting with `apps/runtime/`. |
| `packages/<name>/` | Independently reusable first-party libraries. |
| `plugins/<name>/` | First-party external runtime plugins, each with its own manifest and build/test instructions. |
| `sdk/<language>/` | SDKs for external plugin or client developers. |
| `contracts/<protocol>/` | Versioned public wire schemas and protocol test vectors. |
| `examples/<name>/` | Runnable examples and sample user configuration/workflows. |

Each Elixir component uses its own `mix.exs`, `mix.lock` when it has
dependencies, `lib/`, and `test/`. Dependencies between components must be
explicit and follow the documented architecture. Extract a package only when
a real build, deployment, reuse, or ownership requirement justifies it.

External plugins communicate through documented contracts; they must not
import private runtime implementation modules. Third-party plugins can
live in their own repositories. Installing a plugin at runtime must not
require access to this monorepo or recompilation of the core.

Do not commit empty directory skeletons or create generic shared packages
in anticipation of future requirements. Record and review significant
changes to these boundaries as architecture decisions.
