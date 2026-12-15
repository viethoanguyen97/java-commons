package com.hovispace.javacommons.springtesting.controller;

import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.http.MediaType.APPLICATION_JSON;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.hovispace.javacommons.springtesting.entity.Employee;
import com.hovispace.javacommons.springtesting.repository.EmployeeRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.web.servlet.MockMvc;

/**
 * Full-context test: real controller, service, repository and H2, no mocks.
 * Isolated with a cleanup in {@code @BeforeEach}, not {@code @Transactional}, so the request
 * runs outside the test transaction like a real one.
 */
@SpringBootTest
@AutoConfigureMockMvc
public class EmployeeControllerIntegrationTest {

    @Autowired
    private MockMvc _mockMvc;

    @Autowired
    private EmployeeRepository _employeeRepository;

    @BeforeEach
    void clean_database() {
        _employeeRepository.deleteAllInBatch();
    }

    @Test
    public void test_that_getAllEmployees_returns_saved_employee_from_database_in_json_array() throws Exception {
        Employee saved = _employeeRepository.saveAndFlush(new Employee("grapes"));

        _mockMvc.perform(get("/api/employees").accept(APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(content().contentTypeCompatibleWith(APPLICATION_JSON))
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].id").value(saved.getId()))
                .andExpect(jsonPath("$[0].name").value("grapes"));
    }

    @Test
    public void test_that_getAllEmployees_returns_empty_json_array_when_no_employees_exist() throws Exception {
        _mockMvc.perform(get("/api/employees").accept(APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(0)));
    }

    @Test
    public void test_that_getAllEmployees_returns_all_saved_employees() throws Exception {
        _employeeRepository.saveAndFlush(new Employee("grapes"));
        _employeeRepository.saveAndFlush(new Employee("apples"));

        _mockMvc.perform(get("/api/employees").accept(APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(2)))
                .andExpect(jsonPath("$[*].name", containsInAnyOrder("grapes", "apples")));
    }

    @Test
    public void test_that_getEmployeeById_returns_saved_employee_from_database() throws Exception {
        Employee saved = _employeeRepository.saveAndFlush(new Employee("grapes"));

        _mockMvc.perform(get("/api/employees/{id}", saved.getId()).accept(APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(content().contentTypeCompatibleWith(APPLICATION_JSON))
                .andExpect(jsonPath("$.id").value(saved.getId()))
                .andExpect(jsonPath("$.name").value("grapes"));
    }

    @Test
    public void test_that_getEmployeeById_returns_404_when_id_does_not_exist() throws Exception {
        Employee saved = _employeeRepository.saveAndFlush(new Employee("grapes"));

        _mockMvc.perform(get("/api/employees/{id}", saved.getId() + 1).accept(APPLICATION_JSON))
                .andExpect(status().isNotFound());
    }
}
