# Ningyōshi (人形師)

*Local by design. Distributed by choice.*

Ningyōshi is an open-source project to build an event-driven agent runtime
in Elixir on the BEAM. The goal is to run a workflow on a laptop, connect
to an always-on service when useful, and pick up the work from either side.
One installation is intended to coordinate work across many projects and
services; workflows are not tied to a single repository.

Imagine a failed build starts an investigation overnight. In the morning
you open the run from your terminal, inspect the failing test, and ask a
different agent to review the proposed patch. The task, evidence, and
pending decisions travel together.

## Project status

We are bootstrapping the development harness and Elixir runtime. There is no
runnable release yet. Our first milestone is a handoff between two coding
sessions working on Ningyōshi itself.

- [Vision, design principles, and first milestone](docs/VISION.md)
- [Working in this repository](AGENTS.md)
- [Development setup and commands](docs/guides/development.md)
- [Development harness](.harness/README.md)
- [Repository layout](docs/REPOSITORY_LAYOUT.md)
- [Work items and backlog](https://github.com/ningyoshi/ningyoshi/issues)

## License

Copyright (C) 2026 Christopher Schmitt

Ningyōshi is licensed under the [GNU Affero General Public License, version 3](LICENSE).
