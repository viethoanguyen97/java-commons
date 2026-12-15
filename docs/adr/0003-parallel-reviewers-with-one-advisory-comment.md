# 0003. Review every PR with parallel reviewers and one advisory comment

- Status: Accepted
- Date: 2026-12-15

## Context

Agents now open PRs (ADR 0002) and the owner merges them, so the review is the last check before
`master`. The existing `claude-code-review.yml` ran on every PR and reported success, but never
posted anything: on PR #73 it finished after 2 turns and 6 seconds with no output. It also had only
`pull-requests: read`, so it could not have commented. Nothing showed that no review had happened.

## Decision

- **`agent-review.yml`** replaces it. Three read-only agents (Sonnet) review in parallel, each with
  one area: `review-conventions` (correctness, conventions, docs in step), `review-security`,
  `review-tests`. Each writes `.agent/review.json`; `render-review.mjs` validates the three results
  and merges them into **one PR comment**. Each review is a new comment and the previous one is
  hidden as outdated: an edited comment sends no notification and stays above the newer commits.
- **Advisory**: findings never fail the check; the owner decides. A reviewer that gives **no valid
  result does fail it**, so a missing review cannot look like a clean one.
- The last job keeps the name **`claude-review`**, a required check in the `master` ruleset.
- **Skipped** for docs-only PRs (Markdown and images, but not `CLAUDE.md`, `.claude/` or `.github/`),
  drafts, forks (no secrets), and pushes that leave the PR's own diff unchanged, compared by
  `git patch-id`. `update-pr-branches.yml` merges `master` into every open PR, and each of those
  pushes would otherwise pay for three reviews.
- **Bounds**: the jobs that run Claude cannot write to the PR. Reviewer instructions and the render
  script come from the base branch, so a PR cannot rewrite its own reviewer. The script defuses
  @mentions, links, images and HTML (other workflows use HTML comments as markers), and drops line
  numbers that the file does not have.
- **`agent-issue-closed.yml`** removes `agent:*` and `needs-human` from an issue when it closes.

## Alternatives considered

- Giving the old workflow `pull-requests: write`: the smallest change, but the 2-turn run shows the
  permission was not the only problem, and a failed review would still look green.
- One reviewer for everything: cheaper, but a long checklist gets a shallow pass on each item.
- Letting a reviewer approve the PR: in the first full run (#74) most findings were wrong, so an
  approval would say little. The owner decides.
- Letting `blocker` findings fail the required check: a false positive would then block a merge.
  Reconsider once the metrics show how often blockers are right.

## Consequences

- Each reviewed push costs three Sonnet runs instead of one.
- If a reviewer fails (rate limit, expired token), the PR cannot merge until the job is rerun.
- The first version of a new reviewer is taken from the PR that adds it; changes to an existing
  reviewer take effect only after merge.
