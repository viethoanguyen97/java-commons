# spring-testing

Reference module for Spring Boot testing patterns, around an `Employee` REST API
(`EmployeeController` → `EmployeeService`/`EmployeeServiceImpl` → `EmployeeRepository`, H2).

Shows:
- web slice test with `@WebMvcTest`, `MockMvc` and `@MockitoBean` (`EmployeeControllerUnitTest`)
- service test with `@SpringJUnitConfig` and `@MockitoBean` (`EmployeeServiceUnitTest`)
- JPA tests on H2 with `@DataJpaTest` / `TestEntityManager` (`EmployeeRepositoryIntegrationTest`, `EmployeeServiceIntegrationTest`)
- `EmployeeControllerIntegrationTest` is an empty placeholder: a full `@SpringBootTest` + `MockMvc` example is still to do.

When adding a testing pattern, add it here as an example, named `*UnitTest` or `*IntegrationTest`.
See the root `CLAUDE.md` for where the Spring Boot 4 test annotations live now.
