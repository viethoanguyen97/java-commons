# Agent workflow

How an issue becomes merged code in this repository, who does what, and what to do when an agent
stops. This page describes how it works now; the reasons are in the
[decision records](../adr/README.md).

The idea: you work in GitHub issues and pull requests, not in an agent session. You decide twice,
**when you approve the plan** and **when you merge the PR**. Agents do the work in between.

To run the same flow on your own machine, see [local.md](local.md).

- [From issue to merge](#from-issue-to-merge)
- [Issue states](#issue-states)
- [Review of a PR](#review-of-a-pr)
- [When CI is red](#when-ci-is-red)
- [What agents cannot do](#what-agents-cannot-do)
- [When something is stuck](#when-something-is-stuck)
- [Reference](#reference)

## From issue to merge

```mermaid
sequenceDiagram
    actor Owner
    participant Issue as GitHub issue
    participant Agents as Agents in CI
    participant PR as Pull request

    Owner->>Issue: Open from a template
    Issue->>Agents: agent:triage
    Agents->>Issue: Type, size, modules, or questions
    Agents->>Issue: Plan (and an ADR for a bigger decision)
    Note over Owner,Issue: Decision 1: is this the right plan?
    Owner->>Issue: /approve
    Issue->>Agents: agent:ready
    Agents->>PR: Code, tests and docs on agent/issue-n
    PR->>Agents: CI and review run
    Agents->>PR: One review comment, and fixes if CI is red
    Note over Owner,PR: Decision 2: merge?
    Owner->>PR: Merge
    PR->>Issue: Closes the issue, state labels removed
```

1. Open an issue from a template: integrate technology, feature, bug or chore. The template sets
   `agent:triage`, which starts the workflow.
2. Answer questions if triage or the architect asks any. A normal comment is enough.
3. Read the plan. Comment one of these as the first line of a new comment (an edited comment
   triggers nothing):
   - `/approve` starts the implementation.
   - `/replan <what to change>` gets a new plan.
4. Review the PR and merge it.

## Issue states

The `agent:*` label of an issue is its state, so the issue list is the dashboard.

```mermaid
stateDiagram-v2
    [*] --> triage: issue template
    triage --> plan: clear enough
    plan --> planned: plan posted
    planned --> plan: /replan
    planned --> ready: /approve
    ready --> in_progress: implementer starts
    in_progress --> review: PR opened
    in_progress --> needs_human: blocked or failed
    needs_human --> ready: owner fixes the cause
    review --> [*]: merged, issue closed
    in_progress: in-progress
    needs_human: needs-human
```

`needs-human` is also added next to `agent:triage` or `agent:plan` while an agent waits for your
answer. To see everything that waits for you, filter issues and PRs by `label:needs-human`.

## Review of a PR

`agent-review.yml` runs on every PR, whoever wrote it.

```mermaid
flowchart LR
    push([PR opened or pushed]) --> scope{Code changed<br/>since last review?}
    scope -- "no: docs only,<br/>or only master merged in" --> skip([Skipped, counts as passed])
    scope -- yes --> conventions[review-conventions]
    scope -- yes --> security[review-security]
    scope -- yes --> tests[review-tests]
    conventions --> render[render-review.mjs<br/>validates and merges]
    security --> render
    tests --> render
    render --> comment([New PR comment,<br/>the previous one is hidden])
    render -- "a reviewer gave no result" --> fail([claude-review fails])
```

Findings are advice and never block a merge, and the reviewers never approve a PR. Check a finding
before you act on it: reviewers can be wrong. A `blocker` finding still deserves an answer before you
merge. `claude-review` is red only when a reviewer did not finish, so a missing review cannot look
like a clean one.

## When CI is red

`agent-ci-fix.yml` runs for `agent/*` and `dependabot/*` branches only. On your own branches, red CI
is yours to fix.

```mermaid
flowchart TD
    red([CI failed]) --> count{3 attempts used?}
    count -- yes --> human([needs-human])
    count -- no --> who{Branch?}
    who -- "agent/*" --> doctor[ci-doctor]
    who -- "dependabot/*" --> migrator[upgrade-migrator]
    doctor --> result{Result}
    migrator --> result
    result -- fixed --> pushfix[Push the fix]
    result -- "infra, e.g. Maven Central 429" --> rerun[Rerun the failed jobs]
    result -- blocked --> human
    pushfix --> ci[CI runs again]
    rerun --> ci
    ci -- still red --> red
    ci -- green --> done([Ready for the owner])
```

A green Dependabot PR is merged automatically, unless an agent changed it: then it gets
`needs-human` and waits for you. Dependabot proposes a new version only after 7 days, because hijacked
releases are usually found within days; security updates come at once.

## What agents cannot do

Issues, PRs, logs and release notes are untrusted text that an agent reads. So agents do not act on
GitHub themselves: they write files in a job whose token can only read. A second job on a fresh machine
checks those files, using scripts from `master`, and acts. Agents that run code have no web access.
[ADR 0004](../adr/0004-agents-hold-no-credential-that-can-write.md) has the reasons.

```mermaid
flowchart LR
    text[/Issue, PR, diff, CI log/] --> agent
    agent[Agent job<br/>read-only token] --> files[/"Changed files,<br/>results in .agent/"/]
    files --> script[Publish job<br/>checks, then acts]
    script -- "allowed" --> github[(GitHub)]
    script -- "touches .github/ or .claude/" --> refused([Refused])
```

- They never merge.
- In CI they cannot change `.github/` or `.claude/`, so they cannot loosen their own rules.
- A PR cannot change its own reviewer: the reviewer's instructions come from `master`.
- Only the repository owner can start the issue workflow, and only on issues the owner wrote.
- Agents that work on an issue, fix CI or answer `@claude` get only the comments of the owner and of
  our own bots. If another person's comment matters, repeat it in your own.

The exception is `claude.yml`: when the owner mentions `@claude`, that run can push to a branch.
It does not run on PRs from forks or on issues by other people.

**Issues by other people.** The author of an issue can hide text in it (HTML comments, which GitHub does
not show) and can edit it after you approved the plan. So agents refuse such issues. To work on one,
open your own issue and describe it in your own words, then mention your issue in theirs. Do not copy
their text, and do not link to their issue from yours: the architect can open links.

## When something is stuck

| You see | Likely cause | Do |
|---|---|---|
| Nothing happens after `/approve` | The comment was edited, not new, or the issue is not `agent:planned` | Post a new comment with `/approve` as its first line |
| `needs-human` on an issue | The agent has a question or is blocked; its last comment says why | Answer in a comment during triage or planning. After a blocked implementation, fix the cause, then replace `needs-human` with `agent:ready` |
| `needs-human` on a PR | 3 CI-fix attempts used, the agent is blocked, or an agent changed a Dependabot PR | Read the last CI-fix comment, then fix or merge it yourself |
| `claude-review` is red | A reviewer did not finish (rate limit, expired token) | Rerun the failed jobs |
| `429 Too Many Requests` in a CI log | Maven Central rate limit, not your code | Rerun the failed jobs |
| Agent PRs get no CI run, or `/approve` starts nothing | `PR_UPDATE_TOKEN` is missing or expired | Replace the secret for both Actions and Dependabot |

## Reference

| Workflow | Starts on | Agents (model) |
|---|---|---|
| [`agent-intake.yml`](../../.github/workflows/agent-intake.yml) | `agent:triage` or `agent:plan` label, owner comment | [`triage`](../../.claude/agents/triage.md) (Haiku), [`architect`](../../.claude/agents/architect.md) (Opus) |
| [`agent-implement.yml`](../../.github/workflows/agent-implement.yml) | `agent:ready` label | [`implementer`](../../.claude/agents/implementer.md) (Sonnet) |
| [`agent-review.yml`](../../.github/workflows/agent-review.yml) | PR opened or pushed | [`review-conventions`](../../.claude/agents/review-conventions.md), [`review-security`](../../.claude/agents/review-security.md), [`review-tests`](../../.claude/agents/review-tests.md) (Sonnet) |
| [`agent-ci-fix.yml`](../../.github/workflows/agent-ci-fix.yml) | CI failed on an agent or Dependabot PR | [`ci-doctor`](../../.claude/agents/ci-doctor.md) (Sonnet), [`upgrade-migrator`](../../.claude/agents/upgrade-migrator.md) (Opus) |
| [`agent-issue-closed.yml`](../../.github/workflows/agent-issue-closed.yml) | Issue closed | none |

Keep `PR_UPDATE_TOKEN` small: a fine-grained token for this repository only, with Contents, Issues and
Pull requests read/write, **without** Workflows, and with an expiry date.
Without Workflows, GitHub may refuse automatic merges and updates of PRs that change workflow files, such as
Dependabot updates of actions. Merge those yourself.

| Secret | Needed for | Set it for |
|---|---|---|
| `CLAUDE_CODE_OAUTH_TOKEN` | Every agent run | Actions and Dependabot |
| `PR_UPDATE_TOKEN` | Pushing agent commits and opening PRs so that CI starts; `/approve` | Actions and Dependabot |

Decisions: [0001 control plane](../adr/0001-github-issues-as-agent-control-plane.md),
[0002 implementation and CI fixes](../adr/0002-agents-implement-and-fix-ci-in-bounded-loops.md),
[0003 reviewers](../adr/0003-parallel-reviewers-with-one-advisory-comment.md).
