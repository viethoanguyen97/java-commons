# 0004. Agents hold no credential that can write

- Status: Accepted
- Date: 2026-12-15

## Context

Agents read text that others can influence (issues, release notes, logs, web pages), and some of them
run code (Maven, its plugins, tests, new dependency versions). ADR 0002 kept the push token out of the
agent step, but in the same job. A check of all workflows showed that this was not enough:

- The step after the agent ran `agent-commit-push.sh` from the working tree with `PR_UPDATE_TOKEN`.
  The agent could edit that script, and code it ran could change anything else on the machine.
- `id-token: write` let any code in the job request a Claude app token that can push.
- A plain `Read` rule covers every file on the machine, not only the repository.
- `dependabot-auto-merge.yml` did not check for forks: an outside PR from a branch named
  `chore/sync-dependency-docs` could have changed `CLAUDE.md`, which steers every agent, unreviewed.

## Decision

- **An agent job is read-only.** It gets a `GITHUB_TOKEN` with read permissions, no `id-token`, and no
  other secret than Claude's own token. Its work leaves as a patch and text files in an artifact.
- **A separate job publishes.** It runs on a fresh machine, takes its scripts from `master`, checks
  which paths the patch changes, and only then commits, pushes, comments or labels.
- **Agents that run code have no web access**, and agents with web access have no shell.
- **Tool rules are paths, not whole tools** (`Read(./**)`), with `--permission-mode default`, so a tool
  that is not listed is denied.
- `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` keeps Claude's token out of the commands it runs.
- Jobs that run agent or PR code with secrets restore the Maven cache but never save it.
- Automatic merges exclude forks, and Dependabot waits 7 days before it proposes a new version.
- Actions are pinned to commits; Dependabot updates the pins.

## Alternatives considered

- **Keep one job and restore the scripts before pushing:** fewer jobs, but code that ran in the job can
  leave a background process or change other programs on the machine.
- **Scan the agent's output for tokens:** easy to get around by encoding them.
- **No Maven for agents:** safest, but they could not test their work.

## Consequences

- Claude needs its own token to run, so a token leak through an agent stays possible, only harder. The
  token can be revoked; it gives no access to the repository.
- `claude.yml` is the exception: it holds a token that can push in the same job, so it runs only for the
  owner, on the owner's issues and same-repository PRs.
- Code with access to Docker can get around the process isolation on the runner. We accept this,
  because the integration tests need Docker.
- The `upgrade-migrator` cannot open migration guides. It uses the release notes in the PR and the
  sources, and reports `blocked` otherwise.
- Each implementation and CI fix needs two or three jobs, which costs about a minute.
