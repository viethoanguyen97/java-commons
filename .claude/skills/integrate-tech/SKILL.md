---
name: integrate-tech
description: Playbook for integrating a new technology (library, framework, datastore, broker, observability tool) into this Spring Boot playground - from version check through ADR, module, Testcontainers tests and docs. Use for issues of type integration, or any request to add or try out a technology here.
---

# Integrate a technology

The goal of every integration: a small, realistic example that a test proves works. Not a demo
that only runs by hand.

## 1. Check what exists and what versions apply
- Is it managed by the Spring Boot BOM? Look in
  `~/.m2/repository/org/springframework/boot/spring-boot-dependencies/<boot.version>/*.pom`
  or the Boot docs for the version in the root `pom.xml`. Prefer a Boot starter
  (`spring-boot-starter-<tech>`) and its auto-configuration when one exists.
- Spring Boot 4 split many starters and test modules. Check the exact artifact names; never
  guess them. If it is not in the BOM, find the latest release on Maven Central and add a version
  property to the root `pom.xml`.
- Search the repo for prior use (`Grep`), so you extend rather than duplicate.

## 2. Decide where it lives
- An existing module if the technology serves that module's story (cache for `spring-testing`'s
  Employee API). Otherwise a new module (follow the `new-module` skill).
- Record the choice in an ADR (`adr` skill).

## 3. Infrastructure
- Anything that runs as a server (database, broker, cache, search) runs in **Testcontainers** for
  tests: `org.testcontainers:testcontainers-<tech>` if it exists, else `GenericContainer` with a
  pinned image tag. Prefer `@ServiceConnection` when the module uses Boot auto-configuration;
  otherwise `@DynamicPropertySource`. Share one container per module through a holder class
  (see `elasticsearch/.../ElasticsearchTestContainer.java`).
- Optional, for running by hand: a `docker-compose.yml` in the module with one service per
  dependency, single node, ports matching `application.properties` defaults.

## 4. Code
- Configuration in `config/` (`*Configuration`), properties with defaults in
  `application.properties`, nothing hard-coded to `localhost` in classes.
- Follow `CLAUDE.md` conventions: `_field` prefix, constructor injection, `jakarta.*`.

## 5. Tests
- One test per acceptance criterion. Unit tests for logic (Mockito), integration tests for the
  wiring against the real container. Async behaviour with Awaitility, never `Thread.sleep`.

## 6. Docs and verify
- Module `CLAUDE.md`: what the example shows, key classes, how tests run, pitfalls you hit.
- Root `CLAUDE.md`: module table row; versions there only.
- Run the `verify` skill. CI runs integration tests on Docker; it needs no change unless the
  technology needs more than Docker.
