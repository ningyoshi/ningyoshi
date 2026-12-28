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
- Derive test cases from the acceptance criteria and behavioral contracts.
  Cover the applicable happy paths, alternative outcomes, invalid inputs,
  denied operations, boundary values, error and recovery paths, and
  permitted and forbidden state transitions. For compound conditions and
  guards, choose cases that distinguish meaningful branches and
  short-circuit behavior. Do not mandate exhaustive path coverage; justify
  omitted cases by behavior and risk.
- Assert meaningful outcomes: returned values, state changes, or relevant
  side effects. A test that only invokes code, checks that a result exists,
  or asserts that an invocation did not raise without checking its outcome
  does not verify behavior.
- Show that important tests detect relevant incorrect behavior where
  practical: reproduce a regression before the fix, or temporarily perturb
  a critical decision in an isolated worktree or scratch environment and
  observe a targeted failure. Restore the candidate code and verify it is
  unchanged afterward, and record the check and its result. If a check is
  impractical, record the reason. Do not require a mutation-testing
  framework or artificially failing assertions.

### Do not game coverage

- Never change formatting, control flow, exclusions, test selection,
  thresholds, or coverage configuration merely to improve a coverage
  report or obtain a passing check. Do not weaken or remove assertions,
  hide failures, or add tests that only execute code. Coverage is a
  diagnostic signal, not a target or proof of behavior.
- A coverage increase alone is not a reason for a change. Legitimate
  refactors, exclusions, or policy changes need a stated rationale and
  independent verification. Changes that alter measurement scope also
  require separate explicit maintainer approval.
- Coverage percentages and test counts are not pass/fail substitutes for
  verification. Agent instructions and review cannot prevent deliberate
  metric manipulation; reviewers assess behavior and risk directly.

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
who should take that action. Keep the update concise: record only
actionable findings, non-obvious decisions, verification results, and
unresolved risks. Do not duplicate the diff, acceptance criteria, or CI
results; link to them. Edit the step's existing comment on later pushes
instead of posting a new one. A fresh session should be able to continue
from the issue, PR, and repository without access to the original conversation.
