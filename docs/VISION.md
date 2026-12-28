# Vision

A developer should be able to start a task locally, delegate part of it to
an always-on worker, and take it back without reconstructing the assignment
from chat history. The same workflow should also run entirely on one machine.

Today, moving between an interactive coding session and a background job
can mean rebuilding context by hand. Which revision did the agent test?
What did the reviewer flag? Is it safe to repeat the last action?
Ningyōshi aims to make those answers part of the run.

Software development is our first use case, not a boundary of the runtime.
Other workflows may start from an incoming message, a scheduled check, or a
monitoring alert. A single always-on installation should coordinate work
across an organization's projects and services, not require a separate
runner per repository.

## Design principles

### Prefer boring code

Choose established patterns and idiomatic code that the next contributor
can understand, test, and change. For example, someone investigating a
failed workflow should be able to follow the state transition and see
where the retry decision was made. When two designs meet the requirements,
prefer the one that makes that path easier to trace.

### Start locally and connect by choice

A local run needs no Ningyōshi server or hosted account. A selected model
or integration may require a network connection. Connecting to a shared
runtime gives a developer a way to inspect, pause, or resume authorized
work. Offering the local machine as a worker requires a separate opt-in.

### Orchestrate work across project boundaries

A workflow run is the central unit of execution and evidence, not a
repository or project. A run can require zero, one, or multiple repositories
and other resources such as issue trackers, databases, and APIs. It can
create related runs and wait for their results. Projects are resources that
runs may target, not mandatory execution boundaries. Local single-project
work remains a first-class use case.

One installation should support dozens of services with shared, reusable
workflow definitions, explicit project-specific overrides, and both global
and project-level resource limits. Access to each resource must be separately
authorized; cross-project work does not grant blanket access. Preserve
workspace isolation and evidence for each affected resource. Examples include
coordinated dependency updates and investigation of failures across services.
See [ADR 0003](adr/0003-run-centric-orchestration.md) for the domain decision.

### Extend a running installation

Operators should be able to register a new event source, tool, or model
provider without recompiling the core. Adapters translate external data
into versioned contracts. The runtime validates inputs at the boundary
before they enter the typed Elixir core. Plugin authors should be free to
choose their implementation language.

### Choose the executor at each step

Planning, implementation, and review may use different models or coding
harnesses. A workflow declares the capabilities each step needs. The run
records the selected executor and model when known. If a replacement lacks
a required capability, surface the mismatch before dispatch.

A handoff carries the task, relevant artifacts, and outstanding decisions.
It must work even when a provider's private session state cannot be exported.

### Make the workflow explicit

A documentation change may need only a link check. A code change may need
two independent reviews, a correction cycle, and human approval. The workflow
defines these steps, their order, and what happens when a check fails.
The run retains the workflow version it started with so later edits do
not silently change work in progress.

### Preserve evidence and human control

For each step, make the actor, inputs, outputs, checks, and decisions
inspectable by authorized participants. Record skipped checks and their
reasons. Keep secrets out of the history. A workflow can request access
only within the permissions granted by the operator.

### Recover deliberately

Use BEAM supervision to restart processes and durable records to recover
work. If a worker disconnects after asking GitLab to open a merge request but before
recording the result, check the remote state before retrying. If the outcome
cannot be established, pause and expose the uncertainty to the operator.

## How we will build it

During bootstrap, the repository holds the specifications, roles, and
workflow definitions. GitHub Issues track development work items, and
issues and pull requests hold step outcomes and handoffs. A maintainer
coordinates existing coding agents. We will use these runs to decide
which parts to automate first.

As Ningyōshi takes over coordination, specifications and architecture
decisions stay in version control. The product can accept tasks from
external trackers such as GitHub or GitLab or from local sources. The
bootstrap's use of GitHub does not constrain the product. Each run records
the task revision or snapshot it actually used.

## First milestone

One agent makes a small change to Ningyōshi. A second agent starts with
a fresh session and reviews the change using only the repository, the
issue, and the linked handoff record. The maintainer can reproduce the result.

The exercise succeeds when the reviewer can independently identify the
acceptance criteria, locate the exact diff, rerun the checks, and record
a verdict with any unresolved findings. Missing information becomes a
concrete improvement to the harness.

## Scope

The first milestone requires no cluster, graphical workflow editor, or
native model client. We will defer decisions about transport, storage,
and workflow syntax until the handoff exercise gives us evidence for them.
The first milestone does not require multi-project execution, but its design
must not make a single repository a mandatory property of a run.
