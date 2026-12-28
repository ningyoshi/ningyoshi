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
- Inspect changed production code and tests against the acceptance criteria
  and the handoff's behavior-to-test map. Identify missing or weak tests,
  unjustified omissions, and assertions that do not check meaningful
  outcomes, state changes, or relevant side effects. Verify risk-based
  test cases and rerun targeted assertions.
- Check the test suite against the unit-first testing policy in
  [AGENTS.md](../../AGENTS.md). Flag integration tests that duplicate
  unit coverage, and identify untested boundary behavior.
- Verify evidence that important tests detect relevant incorrect behavior,
  or the recorded reason a check was impractical. Confirm any perturbation
  was restored and the candidate code is unchanged.
- Review diff changes to CI, coverage configuration, exclusions, test
  selection, thresholds, and assertions as well as coverage evidence for
  metric manipulation. For a change that alters measurement scope, check
  its stated rationale, explicit maintainer approval, and independent
  verification. Coverage percentages alone never justify acceptance.
- Rerun applicable checks. Treat the developer's report as evidence to
  verify rather than a substitute for inspection.
- Keep the candidate unchanged during review. Report findings with locations,
  impact, and concrete reproduction or reasoning.

## Output

A review using the [review template](../templates/review.md) tied to the
exact candidate revision. Report only actionable findings; update the
existing review comment for a corrected revision instead of posting a new
one.

Return `accepted` when the acceptance criteria are satisfied and no
blocking findings remain. Return `changes_requested` with actionable
findings when required behavioral verification is missing or evidence
suggests metric manipulation, or when another correction is needed.
Return `blocked` if a prerequisite prevents an adequate review or
verification cannot be completed.
