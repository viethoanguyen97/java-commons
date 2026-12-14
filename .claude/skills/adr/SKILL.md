---
name: adr
description: Template and rules for Architecture Decision Records in docs/adr/. Use when writing or updating an ADR, or when a change adds a technology, a module, or a cross-module dependency.
---

# Architecture Decision Records

ADRs live in `docs/adr/NNNN-kebab-title.md`, numbered from `0001` without gaps. Take the next
free number. Add a line to the index in `docs/adr/README.md`. Never rewrite an accepted ADR's
decision: write a new ADR that supersedes it, and set the old one's status to
`Superseded by NNNN`.

## Template

```markdown
# NNNN. Title in the imperative ("Use Testcontainers for integration tests")

- Status: Proposed | Accepted | Superseded by NNNN
- Date: YYYY-MM-DD
- Issue: #N (if any)

## Context
What problem or need, which modules, what constraints (versions, Spring Boot BOM, CI). Facts only.

## Decision
What we do, concretely: dependencies (groupId:artifactId, version source), modules and packages,
configuration, how it is tested.

## Alternatives considered
- Option — why not, in one or two lines.

## Consequences
What becomes easier, what becomes harder, what to watch (build time, Docker in CI, upgrade risk).
```

## Rules

- One decision per ADR. Keep it under one page.
- The architect agent writes ADRs with status `Proposed`. The implementation PR sets `Accepted`
  when it merges.
