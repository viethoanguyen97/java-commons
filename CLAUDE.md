# CLAUDE.md — AI Assistant Guide for agentic-spring-playground

A multi-module Maven playground that simulates an enterprise Java/Spring codebase. It is used to
try out and integrate technologies (Kafka, GraphQL, Elasticsearch, Spring Batch, ...) with an
agentic workflow. This file holds what applies everywhere. Each module has its own `CLAUDE.md`
with module-specific notes and pitfalls; read it before changing that module.

- **Group ID:** `com.hovispace`. The repository was called `java-commons`; the parent artifact and the packages
  (`com.hovispace.javacommons`) keep that name on purpose. Do not rename them. The SonarCloud key follows the
  repository: `viethoanguyen97_agentic-spring-playground`.
- **Java Version:** 25
- **Spring Boot:** 4.2.0 (manages Spring Framework 7.x, Spring Data 4.x, Spring Kafka 4.x, Spring Batch 6.x, Hibernate 7.x, Testcontainers 2.x)
- **Build Tool:** Apache Maven 3.9+ (no wrapper; CI uses the runner's preinstalled Maven). `maven-enforcer-plugin` fails the build early on Maven < 3.9 or a JDK older than the release (25).

---

## Modules

| Module | Base package | Key tech | Needs Docker for ITs |
|--------|-------------|----------|----------------------|
| `common-libraries` | `com.hovispace.javacommons.utilities` | Guava 33.8.0-jre, Kryo 5.7.1, Barcode4j 2.1, ZXing 3.5.4 | no |
| `elasticsearch` | `com.hovispace.javacommons.elasticsearch` | Elasticsearch 9.x Java API Client (`elasticsearch-java` + `elasticsearch-rest5-client`) | yes |
| `java-security` | `com.hovispace.javacommons.javasecurity` (tests only) | Guava, Commons Codec 1.23.0 | no |
| `spring-batch` | `com.hovispace.javacommons.springbatch` | `spring-boot-starter-batch-jdbc`, Spring Batch 6.x, JPA, H2 | no |
| `spring-data` | — | Placeholder, no source yet | — |
| `spring-graphql` | `com.hovispace.javacommons.springgraphql` | `spring-boot-starter-graphql` | no |
| `spring-kafka` | `com.hovispace.javacommons.springkafka` | Spring Kafka 4.x | yes |
| `spring-testing` | `com.hovispace.javacommons.springtesting` | Spring Boot Test, JPA, H2 | no |
| `architecture-tests` | `com.hovispace.javacommons.architecture` | ArchUnit 1.5.1: the conventions below as tests | no |

`architecture-tests` depends on every module with production code. **A new module with production
code must be added as a dependency there**, or the rules never see it.

---

## Build & verify

The build needs JDK 25. If your default JDK is older, set `JAVA_HOME` in `.claude/settings.local.json` (`"env"`).

```bash
mvn clean install -DskipTests                     # build all
mvn test -Dtest='**/*UnitTest'                    # unit tests + architecture rules (no Docker)
mvn test -Dtest='**/*IntegrationTest'             # integration tests (Docker must be running)
mvn test -pl spring-kafka -am                     # one module, building what it depends on
mvn spotless:apply                                # format files changed vs origin/master
mvn spotless:check                                # what CI runs
```

**Definition of done** for a code change: it compiles, `spotless:check` passes, unit tests and
architecture rules pass, and the integration tests of touched modules pass (CI runs them if Docker
is not available locally). New behaviour comes with a test.

`.mvn/maven.config` raises Maven's HTTP retries, because Maven Central rate-limits CI runners (`429 Too Many Requests`).
A 429 in a CI log is infrastructure, not a code failure: rerun the job.

Integration tests start their own infrastructure with **Testcontainers** (Kafka, Elasticsearch).
Never point a test at a fixed `localhost` service; register container addresses with
`@DynamicPropertySource`.

### Agent harness (`.claude/`)
- `settings.json` — shared permissions and hooks. Edits to workflows, hooks and settings ask first.
- `hooks/guard-bash.sh` (PreToolUse) — blocks force-push, push to `master`, `--no-verify`, `reset --hard`.
  It ignores quoted strings and heredoc bodies, so a PR body that mentions these flags is fine.
- `hooks/verify-on-stop.sh` (Stop) — before a turn ends with Java/POM changes, runs `spotless:apply`
  plus unit tests and architecture rules for the changed modules; a failure sends you back to fix it.
  It skips integration tests. It blocks only once per turn: a failure you cannot fix must be reported, not hidden.
- `agents/` — `triage`, `architect` (intake); `implementer`, `ci-doctor`, `upgrade-migrator`
  (execution); `review-conventions`, `review-security`, `review-tests` (PR review). Used by CI and usable locally.
- `skills/` — `verify` (definition of done), `integrate-tech`, `new-module`, `adr`, `work-issue` (the agent workflow
  on this machine, issue to PR). Use them when the task matches.

### Agent workflow (GitHub issues are the source of truth; see `docs/adr/0001` to `0004`)

`docs/agent-workflow/README.md` is the human guide, with diagrams. A PR that changes an agent workflow updates it too.
The local version (`/work-issue`, `docs/agent-workflow/local.md`) repeats the prompts, models and tool rules of
`agent-intake.yml`, `agent-implement.yml` and `agent-review.yml` in `work-issue.sh`: change both together.

Issue state is its `agent:*` label: `agent:triage` → `agent:plan` → `agent:planned` → `agent:ready`
→ `agent:in-progress` → `agent:review`; `needs-human` means an agent is waiting for the owner.
- `agent-intake.yml` runs triage and planning; the owner comments `/approve` or `/replan <feedback>`.
- `agent-implement.yml` implements `agent:ready` issues on `agent/issue-<n>` and opens a PR (`agent-authored`).
- `agent-ci-fix.yml` fixes red CI on `agent/*` and `dependabot/*` PRs, at most 3 attempts, then `needs-human`.
- `agent-review.yml` runs the three reviewers on every PR with code changes and posts one comment per review.
  Findings are advisory; a reviewer without a result fails the required check `claude-review` (rerun the job).
- `agent-issue-closed.yml` removes the state labels when an issue closes.
- Agents work only on issues the owner wrote, and read only comments by the owner and our own bots.
- An agent job has a read-only token and hands over a patch; a separate publish job, with scripts from `master`,
  checks and pushes it. Never give an agent job a write permission, `id-token` or another secret (`docs/adr/0004`).
- Agents never merge, and never change `.github/` or `.claude/` in CI (the push script refuses it).

When you work on an issue locally, read its latest `<!-- agent-plan -->` comment and the ADR on
branch `agent/issue-<n>`, build on that branch, and follow the plan's Verification section.
ADRs live in `docs/adr/`.

---

## Conventions (enforced by `architecture-tests` unless marked)

- **Packages:** `com.hovispace.javacommons.<module>.<layer>`; layers: `controller`, `service`
  (`service.impl`), `repository`/`dao`, `entity`/`model`, `dto`, `config`/`configuration`,
  `resolver`, `store`, `producer`, `consumer`, `processor`.
- **Private instance fields use an underscore prefix:** `private final EmployeeRepository _employeeRepository;`
  Exempt: classes in `entity`, `model` and `dto` packages (JPA/Jackson/GraphQL map field names), records, enums.
- **Constructor injection only** — no `@Autowired` fields.
- **`jakarta.*`, never `javax.*`** for persistence, injection, validation, servlet.
- `@Configuration` classes live in a `config` or `configuration` package. Name them `*Configuration` (not enforced).
- `@RestController` classes are named `*Controller`; `*ServiceImpl` implements its `*Service` interface.
- GraphQL resolvers: `*Query`, `*Mutation`, `*Resolver` (not enforced).
- **Test names:** `*UnitTest` or `*IntegrationTest`. Surefire runs nothing else, so any other name never runs (enforced by `TestNamingUnitTest`).
- **Formatting:** Palantir Java Format via Spotless, applied only to files changed from `origin/master`.

## Testing stack

JUnit Jupiter 6, Mockito with `@ExtendWith(MockitoExtension.class)`, AssertJ (preferred for
assertions), Awaitility (async, e.g. Kafka consumers), Hamcrest 3.0, Spring Boot Test, H2 for JPA, Testcontainers 2.x.
All managed by the Spring Boot BOM.

---

## Spring Boot 4 pitfalls (all modules)

- **Test module split:** `@WebMvcTest` is in `spring-boot-webmvc-test` (`org.springframework.boot.webmvc.test.autoconfigure`);
  `@DataJpaTest` in `spring-boot-data-jpa-test` (`org.springframework.boot.data.jpa.test.autoconfigure`);
  `TestEntityManager` in `spring-boot-jpa-test` (`org.springframework.boot.jpa.test.autoconfigure`).
- **`@MockBean` is removed** — use `@MockitoBean` from `org.springframework.test.context.bean.override.mockito`.
- **Testcontainers 2.x artifacts** are prefixed: `testcontainers-kafka`, `testcontainers-elasticsearch`, `testcontainers-junit-jupiter`.
- Version facts live in this file only. Module `CLAUDE.md` files must not repeat version numbers
  (`.github/workflows/sync-dependency-docs.yml` updates this file, not those).

---

## CI/CD (GitHub Actions)

- `ci.yml` — on push/PR to `master`: **Compile** (+ `spotless:check`) → **Unit Tests** and **Integration Tests**
  (Testcontainers on the runner's Docker) → **Code Quality** on `master` only (JaCoCo, SonarCloud, Codecov).
- `claude.yml` — `@claude` mentions by the repo owner (write access, JDK 25 + Maven).
- `agent-intake.yml`, `agent-implement.yml`, `agent-ci-fix.yml`, `agent-review.yml`, `agent-issue-closed.yml` — see Agent workflow above. `sync-labels.yml` — syncs `.github/labels.txt`.
- `sync-dependency-docs.yml` — keeps README badges and the versions in this file in step with the build.
- `dependabot-auto-merge.yml`, `update-pr-branches.yml` — merge green bot PRs; merge `master` into open PRs.

Secrets: `SONAR_TOKEN` (SonarCloud organization `viethoanguyen97`, project `viethoanguyen97_agentic-spring-playground`), `CODECOV_TOKEN` (Codecov upload), `CLAUDE_CODE_OAUTH_TOKEN`, `PR_UPDATE_TOKEN` (optional).

## Adding a module

1. Standard Maven layout; `pom.xml` with parent `com.hovispace:java-commons:1.0`.
2. Register it in the root `pom.xml` `<modules>` (before `architecture-tests`).
3. If it has production code, add it as a dependency of `architecture-tests/pom.xml`.
4. Package `com.hovispace.javacommons.<modulename>`; tests named `*UnitTest` / `*IntegrationTest`.
5. Add `<module>/CLAUDE.md` with what is specific to it, and a row to the table above.
