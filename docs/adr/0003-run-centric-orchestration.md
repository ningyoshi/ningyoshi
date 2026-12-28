# ADR 0003: Make workflow runs independent of project boundaries

## Context

Ningyōshi must serve both local harness engineering and an always-on
agentic automation platform. A representative deployment manages around
50 microservices. Some work spans several repositories, and other work
(such as responding to incoming messages) requires no repository at all.

A repository-scoped execution model would constrain shared scheduling,
resource management, and cross-service workflows. Later removing that
assumption would affect the domain model and persistence contracts.

## Decision

Treat the workflow run as the central unit of orchestration, state, and
evidence. Projects, repositories, issue trackers, databases, and external
APIs are resources that may be associated with a run. A run may have zero,
one, or multiple resource associations. Related runs may depend on one
another without being required to belong to the same project.

A single installation must support multiple projects and shared workflow
definitions with explicit overrides. Resource access, workspace isolation,
and resource limits apply even when a run crosses project boundaries.
A local standalone run remains valid without a central service.

The [vision](../VISION.md) describes the product requirement, and
[issue #8](https://github.com/ningyoshi/ningyoshi/issues/8) will define the initial architecture.

## Consequences

- Do not require a repository identifier for every run or use a repository
  as the exclusive owner of execution state.
- Support independent authorization and evidence for the resources a run
  touches; association does not confer access.
- Coordinate global and project-level scheduling limits and workspaces.
- Shared workflow definitions are distinct from the project-specific inputs
  selected for a run.
- This decision sets domain boundaries, not a storage schema, tenant model,
  protocol, configuration syntax, or implementation schedule. A minimal
  single-project milestone remains sufficient if it preserves these boundaries.
