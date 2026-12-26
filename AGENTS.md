# Working on Ningyōshi

Read [the project vision](docs/VISION.md) before making design decisions.
It describes the intended product. Check the repository for what exists today.

Read the [development harness](.harness/README.md) for role definitions,
workflow selection, task records, and review handoffs.

## Start a task

1. Select the workflow and role for the current task. Read its acceptance
   criteria and linked specifications. Record the workflow revision.
2. Check the current branch and working tree. Preserve unrelated changes.
3. Work on a dedicated branch. Never push directly to `main`. Open a pull
   request for review and leave the merge to the maintainer.

## Prefer boring, maintainable code

- Follow established practices for the language and the patterns already
  used in the surrounding code. Prefer standard library functions when they
  fit the task.
- Use names that describe intent. Keep control flow, state changes, and
  error handling easy to trace.
- Introduce an abstraction when it solves a concrete problem. A little
  duplication is fine while the common behavior is still unclear.
- If a less familiar approach is necessary, explain the constraint in the
  PR and test the behavior that justifies the extra complexity.

## Make the work reviewable

- Keep the change scoped to the task. Record decisions that affect public
  contracts, permissions, or how a run resumes, including why they were made.
- Check every acceptance criterion. For documentation, verify relative links
  and distinguish planned behavior from available features. For code, run
  the relevant checks and include a regression test for a bug fix.
- Record the commands, results, and any checks you could not run. Keep
  credentials and sensitive payloads out of committed evidence.

## Hand off

Update the task record or PR with the revision under review, what changed,
the evidence, unresolved findings, and the next action. Identify who should
take that action. A fresh session should be able to continue from this record
and the repository without access to the original conversation.
