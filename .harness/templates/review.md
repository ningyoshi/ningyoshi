# Review

- Task issue / URL:
- Reviewer / model (if known):
- Base revision:
- Candidate revision:
- Verdict: accepted / changes_requested / blocked

## Acceptance criteria

Record which criteria were verified and the supporting evidence.

## Behavior and test review

Check changed production code and tests against the acceptance criteria and
behavior-to-test map. Record missing or weak tests, unjustified omissions,
assertions that do not check outcomes, state changes, or relevant side
effects, and whether evidence shows important tests detect relevant
incorrect behavior (or why that check was impractical). Review diff changes
to CI, coverage configuration, exclusions, test selection, thresholds, and
assertions for metric manipulation. Coverage percentages alone never
justify acceptance.

## Findings

For each finding, give a location, observed behavior, impact, and whether
it blocks acceptance. Describe how to reproduce it where possible.

## Independent checks

Record commands and actual results, including targeted assertions rerun and
prerequisites that were unavailable.

## Residual risks
