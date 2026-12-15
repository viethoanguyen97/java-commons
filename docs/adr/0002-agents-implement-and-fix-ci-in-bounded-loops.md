# 0002. Let agents implement approved issues and fix red CI, within fixed bounds

- Status: Accepted; the credential rules are replaced by [0004](0004-agents-hold-no-credential-that-can-write.md)
- Date: 2026-12-14

## Context

ADR 0001 made GitHub issues the control plane and added intake: triage, plan, owner approval.
Approved issues (`agent:ready`) still needed someone to start a session and watch it, and red CI
on agent or Dependabot PRs needed a human to read logs. We want both to run unattended, without
giving an agent the power to change its own guard rails or to merge its own code.

## Decision

- **`agent-implement.yml`**: on `agent:ready` (set by the owner's `/approve`), the `implementer`
  agent (Sonnet) works on `agent/issue-<n>` from the approved plan, runs the `verify` skill with
  Docker available, and writes a commit message, PR body and status. A script commits and pushes;
  the PR is opened with label `agent-authored`; the issue moves to `agent:review`. Blocked or
  failed runs push partial work and set `needs-human`.
- **`agent-ci-fix.yml`**: when CI fails on a PR from `agent/*` (agent `ci-doctor`, Sonnet) or
  `dependabot/*` (agent `upgrade-migrator`, Opus), the agent fixes the root cause, classifies it as
  infrastructure (rerun, no change), or reports it as blocked. **At most 3 attempts per PR**,
  counted by `<!-- agent-ci-fix -->` comments; then `needs-human`.
- **Bounds on every agent run in CI:**
  - The checkout keeps no credentials and the workflow `GITHUB_TOKEN` is read-only for contents.
    The token that can push (`PR_UPDATE_TOKEN`) is only visible to the commit step.
  - `agent-commit-push.sh` refuses changes under `.github/` and `.claude/`.
  - Only owner-triggered issues; only same-repository branches for `workflow_run`.
  - Agents never merge. `dependabot-auto-merge.yml` no longer merges a Dependabot PR that has
    an agent-authored commit; it labels it `needs-human` instead.
- `claude.yml` (`@claude`) gets write permissions and a JDK, so the owner can ask it to push fixes.

## Alternatives considered

- Agents with `gh`/push rights inside the Claude step: fewer moving parts, but a prompt injection
  in an issue, log or release note could then push or merge.
- Unlimited CI-fix retries: a wrong fix loop burns tokens and CI minutes without converging.
- Auto-merging green agent PRs: tempting for `size:S`, but merge stays a human decision until there
  is evidence (see Phase 3: metrics, then an approvals policy for low-risk classes).

## Consequences

- An approved issue becomes a reviewed-ready PR without a human session; humans review and merge.
- `PR_UPDATE_TOKEN` is required (a PAT or GitHub App token with Contents and Pull requests
  read/write). For Dependabot PRs, `CLAUDE_CODE_OAUTH_TOKEN` and `PR_UPDATE_TOKEN` must also be
  set as Dependabot secrets, since workflow runs started by Dependabot only see those.
- Once an agent pushes to a Dependabot branch, Dependabot stops rebasing that PR; `update-pr-branches.yml`
  still merges `master` into it.
- CI-fix attempts are visible as PR comments; the attempt cap is `MAX_ATTEMPTS` in `agent-ci-fix.yml`.
