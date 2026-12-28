# Development harness

We use this harness to develop Ningyōshi with existing coding agents. The
maintainer executes the workflow manually until Ningyōshi can coordinate it.

See the [repository layout](../docs/REPOSITORY_LAYOUT.md) for the placement
of development harness artifacts, project knowledge, source code, and tests.

## Start a run

1. Select an open [GitHub issue](https://github.com/ningyoshi/ningyoshi/issues)
   or create one using the appropriate issue template. Confirm the
   objective, acceptance criteria, and maintainer authorization.
2. Select a workflow from [workflows/](workflows/). Record its source
   revision in the task. Assign an executor to each step when it is reached.
3. Give the executor the task, selected role, applicable specifications,
   and current handoff. Load other context as the task requires.
4. Record the step's outcome and follow its transition. The maintainer
   coordinates retries, pauses, and changes of executor.

The YAML files describe manual workflows. Their structure is provisional.
They are versioned examples of what the runtime will need to support.
They do not require a separate workflow implementation during bootstrap.
A stop state of `pause` suspends execution until the maintainer resolves the
blocker. A stop state of `complete` records the end of the run.

## Task tracking

Choose the appropriate issue template:

- [Work item](../.github/ISSUE_TEMPLATE/task.md): an actionable development
  task with objective, scope, and acceptance criteria.
- [Bug report](../.github/ISSUE_TEMPLATE/bug.md): observed and expected
  behavior, reproduction details, and relevant environment.
- [Feature request](../.github/ISSUE_TEMPLATE/feature.md): a problem or use
  case and desired outcome, without requiring an implementation proposal.
- [Documentation issue](../.github/ISSUE_TEMPLATE/documentation.md): missing,
  incorrect, or confusing documentation.

Before executing a report or request, the maintainer and planner clarify
scope and add independently verifiable acceptance criteria to the existing
issue. Use the same issue throughout; do not create a duplicate work item
just to change its format. A bug fix follows the feature workflow and
includes regression verification at the lowest practical test level. A
feature request follows the feature workflow once accepted for development.
Small documentation-only changes may use the documentation workflow when
the maintainer explicitly authorizes skipping independent review. An issue
label classifies the request; it does not authorize or start execution.

GitHub Issues are the source of truth for development work items, not files
in the repository. Use the GitHub issue number as the task identifier. Keep specifications,
architecture decisions, roles, and workflow definitions in version control.
Do not commit task status, checklists for individual work items, or handoffs
as separate task files.

An open issue represents pending or ongoing work. Record workflow progress,
blockers, assignments, and handoffs in issue comments or the linked PR.
Keep one handoff comment per step and edit it as the revision changes;
do not post a new summary on every push.
Use GitHub's issue state for completion or supersession. Close an issue as
completed only after maintainer acceptance; close superseded work as not
planned and link its replacement. A blocked issue remains open. Link PRs
with `Refs #<issue>`; use closing keywords only if merging is explicitly
the acceptance action. Do not maintain a second status register.

Record the issue URL, the actual task criteria or their snapshot reference,
and the workflow revision for each run. Record approved scope changes in
an issue comment, rather than silently changing the assignment. The issue
and its linked PRs must provide enough context for a fresh session to resume.

These conventions apply to developing Ningyōshi. They do not require the
product to use GitHub as its task source.

## Roles

- [Planner](roles/planner.md)
- [Developer](roles/developer.md)
- [Reviewer](roles/reviewer.md)

The maintainer is the human who resolves blocking questions and decides
whether to merge. One person or agent may perform multiple roles, subject
to the workflow's independence requirements.

## Evidence

Use the [handoff template](templates/handoff.md) to record each step.
Keep records in issue comments or the associated pull request, and link to
them from the issue. Record the selected executor and model if known.

Keep handoffs and reviews concise. Record only actionable findings,
non-obvious decisions, verification results for the current revision, and
unresolved risks. Do not restate the diff, acceptance criteria, repository
instructions, or results already visible in the repository or CI; link to
them instead. Update the step's existing comment when a revision changes.

Give independent reviewers the task, relevant specifications, exact
revision, and evidence. Keep implementation chat history out of the
review context unless the reviewer explicitly needs it.

If the workflow calls for a correction, review the resulting revision
again. Retain the earlier findings and evidence. A failed, blocked, or
skipped check must be visible to the maintainer.

## Checks

Run `git diff --check <base> <head>` on every committed change. Verify
relative Markdown links when documentation changes. For code, run the
applicable component's formatter, compiler, and tests. Apply the unit-first
policy in [AGENTS.md](../AGENTS.md). For new or changed logic, the handoff
records a behavior-to-test map and evidence that important tests detect
relevant incorrect behavior, or why that check was impractical. When an
executable check does not yet exist or cannot run, record the reason.

When a run exposes missing context or a recurring failure, record the
problem as a harness improvement task. Review changes to the harness
with the same care as changes to application code.
