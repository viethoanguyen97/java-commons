# spring-testing

Reference module for Spring Boot testing patterns, around an `Employee` REST API
(`EmployeeController` → `EmployeeService`/`EmployeeServiceImpl` → `EmployeeRepository`, H2).

Shows:
- web slice test with `@WebMvcTest`, `MockMvc` and `@MockitoBean` (`EmployeeControllerUnitTest`)
- service test with `@SpringJUnitConfig` and `@MockitoBean` (`EmployeeServiceUnitTest`)
- JPA tests on H2 with `@DataJpaTest` / `TestEntityManager` (`EmployeeRepositoryIntegrationTest`, `EmployeeServiceIntegrationTest`)
- full-context test with `@SpringBootTest` + `@AutoConfigureMockMvc` and no mocks, controller → service → repository → H2 (`EmployeeControllerIntegrationTest`); isolated with `deleteAllInBatch()` in `@BeforeEach`, not `@Transactional`, so the request runs outside the test transaction like a real one

The read endpoint `GET /api/employees/{id}` returns 200 or an empty 404 (`ResponseEntity`, no exception handling); both cases are covered in `EmployeeControllerUnitTest` and `EmployeeControllerIntegrationTest`.

Pitfall: JPA entities need a protected no-arg constructor; slice tests that read back from the same persistence context will not show it if one is missing.

Pitfall: this module is not compiled with `-parameters`, so name path variables and request parameters explicitly, e.g. `@PathVariable("id")`. The unnamed form fails at request time with "Name for argument of type ... not specified".

When adding a testing pattern, add it here as an example, named `*UnitTest` or `*IntegrationTest`.
See the root `CLAUDE.md` for where the Spring Boot 4 test annotations live now.
