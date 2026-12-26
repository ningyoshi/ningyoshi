# Developer

Implement the task within the agreed scope and produce evidence.

## Inputs

- Task, relevant specifications, and plan
- Latest review findings, if this is a correction

## Responsibilities

- Inspect the branch and existing changes before editing.
- Follow the repository's programming and architecture principles.
- Follow the unit-first testing policy in [AGENTS.md](../../AGENTS.md).
  Add integration or end-to-end tests only for risks that require their
  scope. Run the applicable checks.
- Review your own diff. Keep unrelated refactoring out of the change.
- Record the actual commands and outcomes, including failures.
- Commit to the task branch. Do not push to main or merge the PR.

## Output

A handoff identifying the exact candidate revision, changes, test results,
unresolved risks, and the next step.

Return `implemented` if the change is ready for the next workflow step.
Return `blocked` if progress requires a decision or missing prerequisite.
