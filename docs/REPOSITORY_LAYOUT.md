# Repository layout

This document defines where project artifacts belong. It distinguishes the
initial monorepo layout from directories reserved for later growth.
Create a directory when it has a concrete purpose and contents.

## Initial layout

The development harness and the product share a monorepo. The native
runtime is the first independent Gleam project, located at `apps/runtime/`.
The repository root is not a Gleam package. See
[ADR 0001](adr/0001-monorepo-layout.md) for the rationale.

```text
ningyoshi/
├── AGENTS.md
├── README.md
├── LICENSE
├── apps/
│   └── runtime/
│       ├── gleam.toml
│       ├── manifest.toml
│       ├── src/
│       │   ├── ningyoshi.gleam
│       │   └── ningyoshi/
│       └── test/
├── .github/
│   └── workflows/
├── .harness/
│   ├── roles/
│   ├── workflows/
│   ├── templates/
│   └── README.md
├── docs/
│   ├── VISION.md
│   ├── REPOSITORY_LAYOUT.md
│   └── adr/
│       └── 0001-monorepo-layout.md
└── work/
    ├── README.md
    └── backlog/
```

The Gleam bootstrap introduces the package files and code directories under
`apps/runtime/`. This document does not create them or prescribe the final
runtime architecture. Run component-specific Gleam commands from that
component's directory (for the runtime, `apps/runtime/`).

## Source code and tests

The following source and test paths are relative to `apps/runtime/`.
Other Gleam components follow the same package-local conventions.

| Location | Responsibility |
| --- | --- |
| `gleam.toml` | Component package metadata, target, and dependencies. |
| `manifest.toml` | Resolved dependency versions. Commit this file. |
| `src/ningyoshi.gleam` | Application entry point and composition of the runtime. |
| `src/ningyoshi/<capability>.gleam` | Feature modules and their public functions and types. |
| `src/ningyoshi/<capability>/` | Related modules when a capability needs subdivision. |
| `test/` | Unit tests and necessary integration tests for the component. |
| `test/ningyoshi/` | Tests organized by the corresponding source capability. |
| `test/integration/` | Cross-component tests, when needed. |
| `test/support/` | Test-only helpers, fakes, and fixtures, when shared. |

Keep implementation-specific types and helpers close to the module that
owns them. Name modules for responsibilities rather than generic categories
such as `utils` or `helpers`. Keep the entry point small.

Prefer unit tests for logic and state transitions. Integration tests exercise
real boundaries that cannot be verified adequately in isolation. Follow
the testing policy in [AGENTS.md](../AGENTS.md). Test discovery and selective
execution depend on the chosen runner and must be documented with the
development tooling.

Keep package configuration and dependency manifests within their owning
component. Keep shared development toolchain pins, repository-level
configuration, and any common developer command entry point at the root.
Repository CI, release, and other GitHub automation live under
`.github/workflows/` and run relevant checks in each component directory.
Keep generated build outputs (such as component-local `build/` directories),
local environment secrets, caches, session transcripts, and runtime state
out of version control.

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
| `.harness/templates/` | Task, review, and handoff templates. |
| `.harness/skills/<name>/SKILL.md` | Reusable development skills with focused instructions, when needed. |
| `.harness/checks/` | Harness-specific executable verification checks, when needed. |
| `work/backlog/` | Defined tasks that have not started. |
| `work/active/` | Tasks in progress, including blocked tasks. |
| `work/completed/` | Accepted tasks with their execution record. |

Follow [the harness instructions](../.harness/README.md) and
[work item conventions](../work/README.md) for role assignments,
evidence, and changes of task status. Keep reusable skills separate from
one-off task instructions.

GitHub Actions definitions belong under `.github/workflows/`, development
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

Each Gleam component uses its own `gleam.toml`,
`manifest.toml`, `src/`, and `test/`. Dependencies between packages
must be explicit and follow the documented architecture. Extract a
package only when a real build, deployment, reuse, or ownership requirement
justifies it.

External plugins communicate through documented contracts; they must not
import private runtime implementation modules. Third-party plugins can
live in their own repositories. Installing a plugin at runtime must not
require access to this monorepo or recompilation of the core.

Do not commit empty directory skeletons or create generic shared packages
in anticipation of future requirements. Record and review significant
changes to these boundaries as architecture decisions.
