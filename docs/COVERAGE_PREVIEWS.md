# Browser coverage previews

The Coverage Pages workflow publishes the successful runtime HTML coverage
report from the existing CI workflow. Downloadable JSON and HTML artifacts
remain unchanged.

## One-time setup

In repository Settings → Pages, select **GitHub Actions** as the publishing
source. The `github-pages` deployment environment should allow the default
branch. No extra API token or Hex credential is required.

After merging the workflow, run CI on main or an eligible pull request.
When it succeeds, the Coverage Pages workflow publishes the report site.
An eligible PR gets one bot comment with a direct link, updated on future
successful runs.

## Shields.io badges

The main coverage badges in README use Shields.io endpoint URLs pointing to the
latest successful Elixir 1.20 / OTP 28 report at
`https://ningyoshi.github.io/ningyoshi/main/1.20-28/`. PR reports expose the
same five independent JSON endpoints under `badges/`.

Every payload contains only the metric label, display message, colour and
Shields schema version. Badges show the observed percentage of supported
sites, not a complete coverage claim: blue denotes complete evidence, orange
incomplete evidence and light grey unknown evidence or an empty complete
inventory. An empty inventory is `n/a`. When all supported sites are covered
but evidence is incomplete or unknown, the badge shows the evidence status
instead of an apparent 100%. Percentages are truncated at one decimal to avoid
rounding up to 100%. Blue is informational, not a threshold or gate-pass claim.
Clicking a README badge opens its HTML report with explicit evidence status.
Shields and GitHub cache badge images; updates may not be immediate, and the
badges need the first Pages deployment.

## Security and visibility

The Pages site is public. Hering HTML includes source text and JavaScript.
Only successful CI on the current main commit, or the current head of an open
PR into main created from the same repository by a repository member or
collaborator and originally triggered by that same user, is eligible. Forks
are rejected even when rerun by a collaborator. Failed/incomplete CI never
replaces a good preview.

The privileged workflow runs from the default branch. It never checks out the
candidate PR, runs its code, evaluates its HTML, or reads its secrets. It
downloads the exact `runtime-coverage` artifact and copies its report HTML and
minimal badge metadata (never the raw coverage JSON) to an independent
`coverage-pages` Git branch used as static storage. Deployment uses the
official GitHub Pages actions; the PR comment is written only after a
successful deployment.

The branch stores the latest successful preview for each PR (including closed
PRs) and for main. The report landing pages and PR comment state the measured
commit. A failed or outdated run does not update the preview. Ordinary GitHub
Actions concurrency and artifact expiry apply; rerun CI if a preview was
skipped or canceled. To remove an old preview, remove its directory from the
storage branch and deploy again via a successful eligible CI run. This does
not mutate the source branch.

If Pages is used for another site in the future, move or combine the
publishing setup explicitly rather than silently replacing that site.
