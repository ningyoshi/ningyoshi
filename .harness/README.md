# Development harness

We use this harness to develop Ningyōshi with existing coding agents. The
maintainer executes the workflow manually until Ningyōshi can coordinate it.

See the [repository layout](../docs/REPOSITORY_LAYOUT.md) for the placement
of development harness artifacts, project knowledge, source code, and tests.

## Start a run

1. Select a work item from [work/](../work/README.md) or create one using
   the [task template](templates/task.md).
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

## Roles

- [Planner](roles/planner.md)
- [Developer](roles/developer.md)
- [Reviewer](roles/reviewer.md)

The maintainer is the human who resolves blocking questions and decides
whether to merge. One person or agent may perform multiple roles, subject
to the workflow's independence requirements.

## Evidence

Use the [handoff template](templates/handoff.md) to record each step.
Keep records in the task or in the associated pull request, and link to
them from the task. Record the selected executor and model if known.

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
policy in [AGENTS.md](../AGENTS.md). When an executable
check does not yet exist or cannot run, record the reason.

When a run exposes missing context or a recurring failure, record the
problem as a harness improvement task. Review changes to the harness
with the same care as changes to application code.
