# Work items

During bootstrap, versioned Markdown files are the local task source.
Use the [task template](../.harness/templates/task.md). Keep a stable ID
and move a file from `backlog/` to `active/` when work begins and to
`completed/` after maintainer acceptance. Move it to `superseded/` when a
later decision replaces the task before acceptance, preserving the execution
record and linking the closed work and its replacement. The status field
follows the directory. A blocked task remains active and records the reason.

Keep task definitions and execution records distinct within the file.
The objective and criteria define the assignment. The execution record
describes what happened, including links to PRs, reviews, and evidence.
If a criterion changes during execution, record why and who approved it.

Later, a GitHub or GitLab issue can be another source of the same kind
of assignment. Workflows and roles remain independent of where the
task originates.
