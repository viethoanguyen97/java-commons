# spring-testing

Reference module for Spring Boot testing patterns, around an `Employee` REST API
(`EmployeeController` → `EmployeeService`/`EmployeeServiceImpl` → `EmployeeRepository`, H2).

Shows:
- web slice test with `@WebMvcTest`, `MockMvc` and `@MockitoBean` (`EmployeeControllerUnitTest`)
- service test with `@SpringJUnitConfig` and `@MockitoBean` (`EmployeeServiceUnitTest`)
- JPA tests on H2 with `@DataJpaTest` / `TestEntityManager` (`EmployeeRepositoryIntegrationTest`, `EmployeeServiceIntegrationTest`)
- full-context test with `@SpringBootTest` + `@AutoConfigureMockMvc` and no mocks, controller → service → repository → H2 (`EmployeeControllerIntegrationTest`); isolated with `deleteAllInBatch()` in `@BeforeEach`, not `@Transactional`, so the request runs outside the test transaction like a real one

Pitfall: JPA entities need a protected no-arg constructor; slice tests that read back from the same persistence context will not show it if one is missing.

When adding a testing pattern, add it here as an example, named `*UnitTest` or `*IntegrationTest`.
See the root `CLAUDE.md` for where the Spring Boot 4 test annotations live now.
