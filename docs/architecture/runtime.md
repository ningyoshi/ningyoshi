# Initial runtime architecture

This proposal describes the first functional Ningyōshi harness and the
boundaries it needs to grow into an always-on installation. The existing
runtime is an OTP application scaffold. The design follows the
[vision](../VISION.md), the [Elixir decision](../adr/0002-adopt-elixir.md),
and [run-centric orchestration](../adr/0003-run-centric-orchestration.md).
The [development harness](../../.harness/README.md) provides the first
workflow to exercise. Its YAML is a manual bootstrap format.

## Kernel and dependency direction

The Elixir microkernel in `apps/runtime/` owns orchestration and policy.
The CLI and always-on host compose the same application services with their
own configuration and storage. Public plugin contracts carry requests and
results across the process boundary.

| Boundary | Responsibility and dependencies |
| --- | --- |
| Task intake | A local caller submits a task directly. Event and tracker plugins translate external data into a versioned task snapshot with source identity, source revision or captured payload, and proposed workflow and resources. Intake validates the snapshot and authorizes run creation. For event intake it uses the authenticated source registration and deduplicates stable event IDs within that source. |
| Workflow execution | A validator resolves the definition, named steps, transitions, requirements, and allowed overrides into an immutable execution plan. The runner applies transitions to recorded outcomes. It requests dispatch from the scheduler and persists decisions through runtime-owned storage interfaces. Transition rules operate on domain values and have no dependency on plugins, transport, or storage. |
| Scheduling and policy | The scheduler checks dependencies, permissions, workspace availability, and capacity before issuing a bounded attempt lease. It resolves a compatible executor through the plugin registry and gateway. The coordinator remains the authority for transitions, timeouts, retries, and human decisions. |
| Agent sessions | The gateway passes the selected executor a scoped task, workspace handles, and handoff references. An attempt can record an opaque, executor-scoped session handle for optional resume. A fresh session starts from authorized artifacts and decisions. The executor owns the session, its agent loop, inference, tool calling, and model-specific context. |
| Evidence | The run store records ordered decisions and outcomes. An artifact store holds larger outputs by immutable reference. The runtime exposes authorized run and evidence views to its hosts and validates evidence submitted by plugins. |

Dependencies point from hosts and external adapters toward these public
interfaces. The runner knows capability requirements and domain outcomes.
The plugin gateway knows protocol and lifecycle. Plugins depend on the
public contracts and their external systems. External communication with
trackers, event sources, agents, model providers, and resource services
belongs in independently installed plugins. First-party plugins get the same
entry points and privileges as third-party plugins. The core owns local
execution machinery such as supervision, persistence, and leases.

Use OTP supervision to manage the coordinator, scheduler, and plugin
connections. A process restart restores state from durable records.
Persist the accepted outcome, resulting transition, and evidence references
as one state change. Publish artifacts before committing their references
and reclaim unreferenced artifacts separately.

## Runs, resource permissions, and evidence

A **run** has an installation-unique ID, initiating principal, frozen task
snapshot, resolved workflow revision and inputs, ordered decisions, and
step attempts. A run can have an empty resource set. A **resource binding**
maps a stable run-local alias to an installation resource identity, kind,
pinned input where applicable, and requested operations. Resource identity
includes its namespace or authority so identical repository names on
different hosts stay distinct. A project can be a resource and can define
an administrative scope for limits and overrides. A repository can belong
to a project or be used independently.

An initiating principal must be allowed to start the workflow and request
each binding. Before dispatch, the runtime intersects the principal's
current grants, the installation or resource policy, the step's requested
operations, and the executor's granted scope. It issues only the resulting
step access and refuses dispatch if a required operation is missing. A
source mapping or resource association proposes access. A run relationship
or project membership grants access only through explicit policy. Recheck
on resume, retry, and resource lease renewal. Where a provider needs
credentials, use narrowly scoped, short-lived credentials or brokered
operations. Revocation prevents new dispatch and renewal and triggers
cancellation of affected attempts. In-flight effects may require
reconciliation.

A **run relation** records lineage or another informational link. A
**dependency** names a prerequisite run and the outcome or artifact the
dependent run requires. Reject cycles when registering blocking edges.
Schedule the dependent step when the recorded outcome or artifact satisfies
the dependency and the dependent principal has permission to observe that
outcome or read that artifact, respectively. A terminal prerequisite that
cannot satisfy the dependency, or a required result the principal cannot
access, produces a recorded blocked outcome for operator action. Each run keeps
its own task, state, and permissions.

Record workflow and task revisions, attempt ID, selected plugin and
version, executor and model when reported, actor, inputs and outputs,
affected resource aliases and revisions, check results, skipped checks and
reasons, transitions, and decisions. Evidence is queried by run and can be
filtered by step or resource. Keep secrets out of events and exported
handoffs. Protect raw artifacts with resource-specific access and retain
only the metadata needed to locate and verify authorized evidence. A diff
or summary spanning several resources requires permission for all of them.

For example, a message-only workflow can run with no repository. A coding
run can bind one repository at a commit. A dependency-update run can bind
two repositories from different projects, give an implementation step
write access only to its own checkout, and pass an authorized patch
reference to a related review run. The review run can depend on that
reference and receive read access to the relevant base and candidate.

## Plugins and step executors

1. **Discovery and registration.** An operator installs a package containing
   an executable and a manifest in a configured location or approves an
   explicitly configured endpoint. The manifest declares a stable ID,
   release version, supported protocol versions, capabilities and versions,
   entry point, and requested access. The runtime validates it, rejects
   ambiguous IDs and incompatible contracts, and registers the approved
   release. An explicit reload registers newly installed releases while the
   core is running. Existing attempts retain their selected release.
2. **Negotiation and dispatch.** On connection, the host and plugin agree
   on a supported protocol version. The host checks reported capabilities
   against the approved manifest and selects a compatible capability
   version. For each attempt it validates the request and response against
   versioned schemas with bounded payloads and timeouts. Contract messages
   identify the attempt and correlate requests and results. Match required
   capabilities, executor kind, session constraints, and access before
   sending the task. Record the choice and pause with a diagnostic if no
   approved candidate matches. Operator preferences can rank compatible
   candidates, with stable ordering for ties.
3. **Lifecycle and isolation.** Separate operating-system processes provide
   a crash boundary. The runtime starts, monitors, drains, and stops managed
   plugin processes and tracks equivalent readiness and disconnection for
   remote plugins. On removal, disable new dispatch before draining or
   cancelling active attempts. An incompatible upgrade leaves a pinned
   attempt dependent on its original release or an explicit compatible
   replacement. Apply per-plugin limits and restart backoff. Run local
   plugins with scrubbed environment and access limited to assigned
   workspaces, credentials, and network destinations. Authenticate remote
   plugins. Scope executor and resource operations and artifact access to
   the attempt they serve. Event sources use a separate ingress grant.
   Process separation alone provides fault isolation. Filesystem, network,
   and credential isolation require enforcement by the host or deployment.
   If a deployment cannot enforce the requested boundary, restrict it to
   explicitly trusted plugins or refuse dispatch where policy requires it.

An event-source plugin publishes normalized inputs before a run exists.
For both local and remote sources, the operator binds the approved plugin
identity to a source registration with allowed event types, workflows, and
resource scope. Intake authenticates the plugin, matches the event against
that registration, and resolves the initiating principal from installation
policy. It checks the resulting principal's permission to start the
workflow and request its resource bindings before creating a run. Plugin
payload fields cannot select a principal or expand the registration's
scope. For example, the first message from an approved remote source can
start an allowed message-handling workflow without any attempt lease.

A resource plugin performs operations against its service using the relevant
binding. A
model-provider plugin exposes inference capabilities and model metadata.
An executor performs a workflow step. A complete coding harness can
edit a workspace, run checks, and return a patch and evidence. An inference
endpoint alone cannot satisfy that capability. An external executor may
use a model-provider plugin or its own provider. A text-only step may use
an executor with a single-inference contract. Selection depends on what
the step needs, and the same workflow can select different executors for
planning, implementation, and independent review.

## Local and always-on execution

Standalone mode starts the runtime with the CLI and keeps state and
artifacts on the local machine. The CLI can load a local task snapshot,
resolve a workflow, use installed executors, and advance the run without
a Ningyōshi server. The same definition and inputs can be resolved on an
always-on instance, which keeps state in its own durable store, accepts
events through plugins, and exposes authorized run controls. Host policy
and available plugins can differ. The resolved plan stays pinned and a
missing required capability or grant pauses execution.

A handoff carries the run ID, frozen task and plan, last committed step,
pending decisions, and authorized evidence and source revisions. An
attached client can inspect or control a server-owned run under its own
grants. A local machine can execute steps for that run after separately
opting in as a worker. For a transfer between local and hosted stores,
quiesce at a recorded boundary and preserve the run's identity as the
origin installation ID and its local run ID. Persist relinquishment of the
source's execution authority for that run and ownership generation, naming
one authorized destination. The named destination verifies the transfer
record, imports idempotently for that run and generation, and takes
ownership in the next generation with fresh grants. Other destinations
reject the transfer. An uncertain transfer leaves the source paused until
reconciled. A session handle may resume only
through a compatible executor able to access it. The portable handoff
provides the inputs for a new session.

Recovery uses attempt IDs, lease generations, and durable operation
intent. Reject stale outcomes after cancellation, reassignment, or
transfer. For external mutations, pass a stable operation ID when the
adapter supports deduplication and reconcile the provider's recorded
state before another attempt. On uncertain outcome, pause for an operator.
A lease fencing state writes cannot undo an external effect.

## One installation, many projects

Keep one workflow catalog per installation with immutable revisions.
Definitions declare which inputs, resource aliases, and executor preferences
can be overridden. Resolve a base revision, an explicitly selected
project profile if applicable, and explicit run overrides in that order.
Bind project-specific values by resource alias when a run crosses
projects. Reject ambiguous profiles, undeclared fields, and invalid
bindings. Persist override provenance with the resolved plan. Authorization
and scheduler policy apply independently of overrides.

Give each attempt separate checkout directories per repository and
read-only access to the inputs it needs, with a scratch output area.
Create checkouts from recorded revisions using the resource boundary.
Share caches only within an explicitly allowed trust scope and avoid
shared writable checkouts. Publish changes as artifacts or through
authorized resource operations. Coordinate conflicting publication to
the same target with a resource lease and an expected revision check.

A single scheduler owns admission for an installation. Charge every
attempt to the global pool and to each distinct project scope touched by
its bindings. A projectless attempt still consumes global capacity.
Acquire all required slots together, plus any exclusive resource leases,
or queue without holding partial capacity. Bound concurrent runs or
attempts, worker and plugin slots, and workspace disk and time budgets
according to installation and project policy. Release allocations on
terminal outcomes and reclaim expired leases after checking the worker
or reconciling its effects. Use bounded queues and fair admission among
eligible work so one busy project cannot indefinitely starve others.
Report which capacity or resource constraint is holding an attempt.

## First implementation slice

Use a standalone CLI, a durable local store, an explicit local task
snapshot, one repository at a recorded revision, and one independently
installed coding-executor adapter. Use a fixed demonstration workflow
represented as validated data. Give its implementation and review steps
separate session contexts. Review gets the task, acceptance criteria,
exact base and candidate, and verification evidence. A human accepts or
requests a correction through an explicit transition. The same adapter
can start both sessions. Document one supported trusted local setup.

The slice is complete when these checks pass:

| Check | Observable result |
| --- | --- |
| Unit checks of validation, selection, and transitions | Invalid plans and incompatible executors fail before dispatch. The run model accepts zero, one, or several bindings. A recorded review outcome permits only its declared transition. |
| Protocol and recovery integration | Install a fixture plugin after building the core, discover it, and execute a fixture invocation. Reject an incompatible fixture before it receives a task. Stop the runtime between steps and reopen it with the same task, workflow revision, and evidence, without replaying the completed attempt. |
| Local end-to-end handoff | With no Ningyōshi server, use an external coding harness to make a small repository change and record the exact candidate and check results. Start a fresh review session using the saved handoff. The reviewer can locate the diff, rerun a check, and record a verdict against the candidate. A human records acceptance or requests correction. |

Remote transfer, live event sources, multi-project dispatch, and hardened
isolation are later work. The slice preserves the run, resource, and plugin
boundaries they need. The checks above specify future implementation
behavior.

## Open decisions

| Decision | Alternatives and tradeoffs | Recommendation |
| --- | --- | --- |
| Plugin wire transport | Framed standard I/O is easy to supervise locally. A socket or authenticated HTTP suits independent deployment and adds subscriber or connection management, endpoint discovery, and authentication. | Trial versioned messages over framed standard I/O for the slice. Validate the message contract independently of framing so later transports can reuse it. |
| State and artifact storage | A local transactional file-backed store supports standalone recovery with little setup. A service database enables shared operations and costs more to deploy. An append-only journal makes replay natural and requires indexing and crash-consistent writes. | Start with one durable local writer and atomic transitions. Pick a storage engine after exercising crash recovery and evidence queries. Keep large artifacts outside transition records. |
| Workflow authoring | A fixed data fixture tests kernel semantics early. Declarative YAML or JSON is portable but needs validation, versioning, and override rules. An embedded DSL offers richer composition at the cost of language and trust coupling. | Use the fixed fixture to learn from the handoff. Choose authoring syntax after exercising validation and overrides. |
| Plugin trust and isolation | A trusted subprocess is easy to ship. Sandboxed processes can restrict filesystem and network access with OS-specific setup. Dedicated workers add a stronger deployment boundary and operational cost. | Make the trusted local slice explicit. Define enforceable isolation before supporting plugins outside that trust boundary. |
| Hosted coordination and tenancy | A single coordinator plus a durable store simplifies admission and ownership. Multiple coordinators add availability but require distributed leases and fencing. Separate installations give stronger administrative separation with more operations. | Start with a single authority per installation and explicit project scopes. Revisit tenancy and high availability after measuring contention and deployment needs. |
| Ownership transfer | An explicit checkpoint transfer can support disconnected hosts and needs durable relinquishment and reconciliation. Shared authority simplifies connected handoffs and needs reachable infrastructure. | Keep transfer semantics separate from storage. Exercise portable handoff in the local slice before designing the remote protocol. |

## Review map

| Issue requirement | How to inspect the proposal |
| --- | --- |
| Kernel responsibilities, dependencies, and evidence | Trace the task snapshot through intake, transition, dispatch, and evidence in [Kernel and dependency direction](#kernel-and-dependency-direction). |
| Installable plugins and executor selection | Trace installation, negotiated dispatch, and an incompatible replacement in [Plugins and step executors](#plugins-and-step-executors). |
| Standalone and hosted operation | Follow the same frozen workflow through both modes and the ownership boundary in [Local and always-on execution](#local-and-always-on-execution). |
| Resource-independent runs and shared installation | Trace the message-only and two-project examples in [Runs, resource permissions, and evidence](#runs-resource-permissions-and-evidence) and [One installation, many projects](#one-installation-many-projects). |
| Minimal implementation and unsettled choices | Check the observable results in [First implementation slice](#first-implementation-slice) and the alternatives in [Open decisions](#open-decisions). |
| Independent review and maintainer acceptance | Use the [review template](../../.harness/templates/review.md) to record a verdict against an exact revision in the linked pull request. The maintainer records acceptance through the [feature workflow](../../.harness/workflows/feature.yaml). |
