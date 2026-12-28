# Working on Ningyōshi

Read [the project vision](docs/VISION.md) before making design decisions.
It describes the intended product. Check the repository for what exists today.
Read the [repository layout](docs/REPOSITORY_LAYOUT.md) before introducing
or moving files. Follow the documented ownership and placement rules.
The initial Elixir project belongs in `apps/runtime/`. Run Mix commands
from the owning component's directory, not from the repository root.

Read the [development harness](.harness/README.md) for role definitions,
workflow selection, task records, and review handoffs.

## Start a task

1. Select a GitHub issue and the workflow and role for the current task.
   Read its acceptance criteria and linked specifications. Record the
   issue reference, task snapshot, and workflow revision. Do not create
   repository files to track individual work items.
2. Check the current branch and working tree. Preserve unrelated changes.
3. Work on a dedicated branch. Never push directly to `main`. Open a pull
   request linked to the issue for review and leave the merge to the
   maintainer.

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

## Prefer unit tests

- Test behavior at the smallest practical scope. Unit tests are the
  default for business logic, validation, state transitions, and error
  handling. Prefer deterministic tests without network, database, or
  external process dependencies.
- Keep pure logic separate from I/O where practical. Exercise public
  behavior rather than private implementation details.
- Use integration tests for interactions that unit tests cannot reliably
  verify, such as persistence, plugin protocols, and OTP supervision.
  Reserve end-to-end tests for a small set of important user journeys.
- Avoid repeating unit-level cases in integration suites. Explain the
  distinct risk covered by each new integration or end-to-end test.
- Verify regression fixes at the lowest test level that reproduces the
  failure. Do not trade necessary boundary coverage for a test-count target.

## Make the work reviewable

- Keep the change scoped to the task. Record decisions that affect public
  contracts, permissions, or how a run resumes, including why they were made.
- Check every acceptance criterion. For documentation, verify relative links
  and distinguish planned behavior from available features. For code, run
  the relevant checks and include a regression test for a bug fix.
- Record the commands, results, and any checks you could not run. Keep
  credentials and sensitive payloads out of committed evidence.

## Hand off

Update the GitHub issue or linked PR with the revision under review, what
changed, the evidence, unresolved findings, and the next action. Identify
who should take that action. A fresh session should be able to continue
from the issue, PR, and repository without access to the original conversation.
