---
name: new-module
description: Checklist to add a Maven module to this multi-module repository so it builds, is covered by architecture tests and CI, and is documented. Use when a plan or task says to create a new module.
---

# Add a module

`<name>` is the folder and artifactId (kebab-case, e.g. `spring-cache`); `<pkg>` is the package
suffix with no dashes (e.g. `springcache`).

1. **POM** `<name>/pom.xml`: parent `com.hovispace:java-commons:1.0`, `<artifactId><name></artifactId>`.
   Dependencies without versions when the Spring Boot BOM manages them. For a version the BOM does
   not manage, add a property and a `dependencyManagement` entry in the root `pom.xml`.
   Testcontainers artifacts are `org.testcontainers:testcontainers-<tech>` (2.x naming).
2. **Register** `<module><name></module>` in the root `pom.xml`, before `architecture-tests`.
3. **Architecture tests**: if the module has production code, add it as a `test`-scoped
   dependency of `architecture-tests/pom.xml`. Without this the convention rules never see it.
4. **Layout**: `src/main/java/com/hovispace/javacommons/<pkg>/` with the layer packages from
   `CLAUDE.md`. If it is a Spring Boot app, one `@SpringBootApplication` class at the package root.
   `src/main/resources/application.properties` for defaults.
5. **Tests** in `src/test/java/com/hovispace/javacommons/<pkg>/`, named `*UnitTest` /
   `*IntegrationTest`. Infrastructure through Testcontainers and `@DynamicPropertySource`.
6. **Docs**: `<name>/CLAUDE.md` (what it shows, key classes, how tests run, pitfalls, no version
   numbers) and a row in the module table of the root `CLAUDE.md`. Add a `module:<name>` line to
   `.github/labels.txt` and an option to the module dropdowns in `.github/ISSUE_TEMPLATE/`.
7. **Verify** with the `verify` skill. CI needs no change: it builds every module in the reactor.
