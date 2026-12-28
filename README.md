# Ningyōshi (人形師)

[![CI](https://github.com/ningyoshi/ningyoshi/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/ningyoshi/ningyoshi/actions/workflows/ci.yml?query=branch%3Amain)
[![Runtime line coverage](https://codecov.io/gh/ningyoshi/ningyoshi/branch/main/graph/badge.svg)](https://codecov.io/gh/ningyoshi/ningyoshi)
[![License: AGPL-3.0](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)

*Local by design. Distributed by choice.*

Ningyōshi is an open-source project to build an event-driven agent runtime
in Elixir on the BEAM. Its goal is to coordinate workflows across coding
agents, projects and services, locally or with remote workers, while
preserving evidence and human control.

## Project status

The runtime is in early development, with a validated workflow model,
revision-pinned plans, resource bindings and pure state transitions.
Development workflows are still coordinated manually through the harness.
There is no runnable product release yet.

[Vision](docs/VISION.md) · [Architecture](docs/architecture/runtime.md) · [Backlog](https://github.com/ningyoshi/ningyoshi/issues)

## Development

From a local checkout, install the toolchain pinned in
[`.tool-versions`](.tool-versions), then run the runtime tests:

```sh
cd apps/runtime
mix deps.get
mix test
```

See the [development guide](docs/guides/development.md) for setup, checks
and coverage commands. Coverage measures executable lines, not branches.

- [Contributor instructions](AGENTS.md)
- [Development harness](.harness/README.md)
- [Repository layout](docs/REPOSITORY_LAYOUT.md)

## License

Copyright (C) 2026 Christopher Schmitt

Ningyōshi is licensed under the [GNU Affero General Public License, version 3](LICENSE).
