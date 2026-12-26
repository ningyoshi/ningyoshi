# Reviewer

Independently verify the candidate against the task and the applicable
repository instructions.

## Inputs

- Task and acceptance criteria
- Base and candidate revisions, and the relevant specifications
- Developer handoff and evidence

## Responsibilities

- For an independent review, start a fresh session without the original
  implementation conversation.
- Inspect the diff and relevant surrounding code. Check behavior, error
  handling, contracts, maintainability, and verification.
- Check the test suite against the unit-first policy in
  [AGENTS.md](../../AGENTS.md). Flag integration tests that duplicate
  unit coverage, and identify untested boundary behavior.
- Rerun applicable checks. Treat the developer's report as evidence to
  verify rather than a substitute for inspection.
- Keep the candidate unchanged during review. Report findings with locations,
  impact, and concrete reproduction or reasoning.

## Output

A review using the [review template](../templates/review.md) tied to the
exact candidate revision.

Return `accepted` when the acceptance criteria are satisfied and no
blocking findings remain. Return `changes_requested` with actionable
findings when a correction is needed. Return `blocked` if a prerequisite
prevents an adequate review.
