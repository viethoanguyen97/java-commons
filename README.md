# agentic-spring-playground
[![CI](https://github.com/viethoanguyen97/agentic-spring-playground/actions/workflows/ci.yml/badge.svg)](https://github.com/viethoanguyen97/agentic-spring-playground/actions/workflows/ci.yml)
[![codecov](https://codecov.io/gh/viethoanguyen97/agentic-spring-playground/branch/master/graph/badge.svg)](https://codecov.io/gh/viethoanguyen97/agentic-spring-playground)
[![codebeat badge](https://codebeat.co/badges/1a7ed76d-8417-4035-9ba4-e062bdaef4ab)](https://codebeat.co/projects/github-com-viethoanguyen97-java-commons-master)
[![Quality Gate Status](https://sonarcloud.io/api/project_badges/measure?project=viethoanguyen97_java-commons&metric=alert_status)](https://sonarcloud.io/dashboard?id=viethoanguyen97_java-commons)
<!-- versions:start -->
[![Java](https://img.shields.io/badge/Java-25-orange?logo=openjdk)](pom.xml)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.2.0-6DB33F?logo=springboot)](pom.xml)
[![Spring Framework](https://img.shields.io/badge/Spring%20Framework-7.1.0-6DB33F?logo=spring)](pom.xml)
<!-- versions:end -->

A playground that simulates an enterprise Java application: a multi-module Maven build with Spring,
used to try out and integrate technologies such as Kafka, GraphQL, Elasticsearch and Spring Batch.
Most of the work is done by AI agents that run in GitHub Actions. A human approves the plan and
merges the result.

## How a change is made

```mermaid
flowchart LR
    issue([Issue]) --> plan[Agents triage<br/>and plan]
    plan --> approve{{Owner<br/>approves}}
    approve --> implement[Agent<br/>implements]
    implement --> check[CI and three<br/>reviewer agents]
    check --> merge{{Owner<br/>merges}}
```

To start, open an [issue](https://github.com/viethoanguyen97/agentic-spring-playground/issues/new/choose) from a
template. The [agent workflow guide](docs/agent-workflow/README.md) explains each step, the commands,
and what to do when an agent stops.

### On your own machine

The same flow also runs locally, up to the pull request. Open Claude Code in this repository and type:

```text
/work-issue <describe what you want, or give an issue number>
```

You approve the plan in the chat. See [Run the agent workflow on your machine](docs/agent-workflow/local.md)
for the setup, the steps, and how it differs from the cloud.

## Find your way

- [CLAUDE.md](CLAUDE.md): modules, build commands, conventions (for humans and agents). Each module has its own.
- [docs/agent-workflow](docs/agent-workflow/README.md): how agents plan, implement, review and fix CI.
- [docs/adr](docs/adr/README.md): architecture decisions and their reasons.
