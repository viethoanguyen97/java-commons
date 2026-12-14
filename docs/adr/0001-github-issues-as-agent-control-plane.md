# 0001. Use GitHub issues and labels as the control plane for agents

- Status: Accepted
- Date: 2026-12-14

## Context

This repository is a playground for integrating technologies into a multi-module Spring
codebase, with AI agents doing most of the implementation. Until now each agent session was
started and watched by hand. We want work to flow from an idea to a reviewed pull request with
the owner only stating intent and approving at gates.

The agents run in two places: GitHub Actions (`anthropics/claude-code-action`) and local Claude
Code sessions. Both need one shared view of what is planned, approved and in progress.

## Decision

- **State lives on GitHub issues.** One issue per unit of work. Its `agent:*` label is its state:
  `agent:triage` → `agent:plan` → `agent:planned` → `agent:ready` → `agent:in-progress` →
  `agent:review`, plus `needs-human` whenever an agent stops for a decision. Labels are defined in
  `.github/labels.txt` and synced by `sync-labels.yml`.
- **Intake** (`agent-intake.yml`): issue templates set `agent:triage`; a Haiku `triage` agent
  classifies (type, module, size) or asks questions; an Opus `architect` agent writes an ADR to
  branch `agent/issue-<n>` and posts the plan as a comment. The owner comments `/approve` (or
  `/replan ...`). Nothing is implemented before approval.
- **Agents never hold write tokens in CI.** They write `.agent/*` files; shell steps validate them
  and change labels, comments and branches. Only the repository owner can trigger the workflow.
- **Agent definitions and playbooks live in the repo** (`.claude/agents/`, `.claude/skills/`), so
  CI runs and local sessions follow the same instructions.

## Alternatives considered

- Planning files in the repo (`.planning/`, as GSD does): invisible to CI-triggered agents until
  pushed, and a second state store next to issues.
- A GitHub Projects board as state: needs extra API scopes; labels are enough at this size and
  work with plain `gh`.
- Letting Claude call `gh` directly in CI: simpler, but an injected issue could make it act on
  the repository.

## Consequences

- Every agent step is visible and auditable on the issue.
- Labels set with `GITHUB_TOKEN` start no workflows, so hand-offs between workflows use
  `PR_UPDATE_TOKEN` (the `/approve` → `agent:ready` step) or run in the same workflow (triage → plan).
- Phase 2 (implementation on `agent:ready`, CI-fix loop) builds on this; until then `agent:ready`
  issues are implemented by starting a local session on them.
