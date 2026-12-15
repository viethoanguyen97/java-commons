# Architecture Decision Records

How and why the repository is built the way it is. For how the agent workflow works day to day, see the
[agent workflow guide](../agent-workflow/README.md). Format and rules: `.claude/skills/adr/SKILL.md`.

| # | Decision | Status |
|---|----------|--------|
| [0001](0001-github-issues-as-agent-control-plane.md) | Use GitHub issues and labels as the control plane for agents | Accepted |
| [0002](0002-agents-implement-and-fix-ci-in-bounded-loops.md) | Let agents implement approved issues and fix red CI, within fixed bounds | Accepted |
| [0003](0003-parallel-reviewers-with-one-advisory-comment.md) | Review every PR with parallel reviewers and one advisory comment | Accepted |
| [0004](0004-agents-hold-no-credential-that-can-write.md) | Agents hold no credential that can write | Accepted |
