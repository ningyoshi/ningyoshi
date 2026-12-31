# Ningyōshi (人形師)

<p>
  <a href="https://github.com/ningyoshi/ningyoshi/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/ningyoshi/ningyoshi/ci.yml?branch=main&amp;label=CI&amp;logo=github&amp;style=flat-square" /></a>
  <a href="LICENSE"><img alt="License: AGPL-3.0" src="https://img.shields.io/badge/license-AGPL--3.0-blue?label=License&amp;style=flat-square" /></a>
</p>

<p>
  <a href="https://ningyoshi.github.io/ningyoshi/main/1.20-28/"><img alt="Line coverage of supported sites; open report for evidence status" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fningyoshi.github.io%2Fningyoshi%2Fmain%2F1.20-28%2Fbadges%2Fline.json&amp;style=flat-square&amp;label=Line" /></a>
  <a href="https://ningyoshi.github.io/ningyoshi/main/1.20-28/"><img alt="Statement coverage of supported sites; open report for evidence status" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fningyoshi.github.io%2Fningyoshi%2Fmain%2F1.20-28%2Fbadges%2Fstatement.json&amp;style=flat-square&amp;label=Statement" /></a>
  <a href="https://ningyoshi.github.io/ningyoshi/main/1.20-28/"><img alt="Function coverage of supported sites; open report for evidence status" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fningyoshi.github.io%2Fningyoshi%2Fmain%2F1.20-28%2Fbadges%2Ffunction.json&amp;style=flat-square&amp;label=Function" /></a>
  <a href="https://ningyoshi.github.io/ningyoshi/main/1.20-28/"><img alt="Branch coverage of supported sites; open report for evidence status" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fningyoshi.github.io%2Fningyoshi%2Fmain%2F1.20-28%2Fbadges%2Fbranch.json&amp;style=flat-square&amp;label=Branch" /></a>
  <a href="https://ningyoshi.github.io/ningyoshi/main/1.20-28/"><img alt="Condition coverage of supported sites; open report for evidence status" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fningyoshi.github.io%2Fningyoshi%2Fmain%2F1.20-28%2Fbadges%2Fcondition.json&amp;style=flat-square&amp;label=Condition" /></a>
</p>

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
and coverage commands. Coverage uses Hering's line, statement, function,
branch and condition metrics together with completeness and unsupported-site
evidence.

- [Contributor instructions](AGENTS.md)
- [Development harness](.harness/README.md)
- [Repository layout](docs/REPOSITORY_LAYOUT.md)

## License

Copyright (C) 2026 Christopher Schmitt

Ningyōshi is licensed under the [GNU Affero General Public License, version 3](LICENSE).
