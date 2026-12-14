---
name: verify
description: Definition of done for a code change in this repository - the exact Maven commands to run and what must pass before reporting work as finished or opening a PR. Use before saying "done", before committing, and when asked to verify a change.
---

# Verify a change

Run these from the repository root, in this order. Stop at the first failure, fix it, start again.
The build needs JDK 25 (`JAVA_HOME`).

1. **Format** the files you changed:
   `mvn -q spotless:apply`
2. **Compile everything** (catches breakage in modules that depend on yours):
   `mvn -q clean install -DskipTests`
3. **Unit tests and architecture rules** for the touched modules:
   `mvn test -pl <modules>,architecture-tests -am '-Dtest=**/*UnitTest' -Dsurefire.failIfNoSpecifiedTests=false`
4. **Integration tests** for the touched modules (Docker must run; Testcontainers starts Kafka/Elasticsearch):
   `mvn test -pl <modules> -am '-Dtest=**/*IntegrationTest' -Dsurefire.failIfNoSpecifiedTests=false`
   If Docker is not available, say so plainly and leave this to CI. Do not report it as passed.
5. **Formatting check**, as CI runs it: `mvn -q spotless:check`

## Done means

- All of the above pass, or each skipped step is named with the reason.
- Every acceptance criterion from the issue or plan has a test, named `*UnitTest` or
  `*IntegrationTest`, and you ran it.
- New module with production code: it is a dependency of `architecture-tests/pom.xml`.
- `CLAUDE.md` (root table, and the module's own file) reflects what changed. Versions only in the root file.
- No unrelated changes in the diff (`git diff --stat` against `origin/master`).

## Reporting

State what ran and the result, with the failing output if any. "Tests pass" only if you saw them
pass in this session. Never weaken or delete a test to make it pass; if a test is wrong, say why
and change it in its own commit.
