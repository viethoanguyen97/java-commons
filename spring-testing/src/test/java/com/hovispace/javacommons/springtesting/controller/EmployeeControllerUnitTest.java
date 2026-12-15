package com.hovispace.javacommons.springtesting.controller;

import static java.util.Collections.singletonList;
import static org.hamcrest.Matchers.*;
import static org.mockito.Mockito.when;
import static org.springframework.http.MediaType.APPLICATION_JSON;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultHandlers.print;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import com.hovispace.javacommons.springtesting.entity.Employee;
import com.hovispace.javacommons.springtesting.service.EmployeeService;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(EmployeeController.class)
public class EmployeeControllerUnitTest {

    @Autowired
    private MockMvc _mockMvc;

    @MockitoBean
    private EmployeeService _employeeService;

    @Test
    public void test_that_getAllEmployees_returns_all_employees_in_json_array() throws Exception {
        List<Employee> employees = singletonList(new Employee("grapes"));

        when(_employeeService.getAllEmployees()).thenReturn(employees);

        _mockMvc.perform(get("/api/employees").contentType(APPLICATION_JSON))
                .andDo(print())
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].name", is("grapes")));
    }

    @Test
    public void test_that_getEmployeeById_returns_employee_in_json_when_id_exists() throws Exception {
        Employee employee = new Employee("grapes");
        employee.setId(1L);

        when(_employeeService.getEmployeeById(1L)).thenReturn(Optional.of(employee));

        _mockMvc.perform(get("/api/employees/1").accept(APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id", is(1)))
                .andExpect(jsonPath("$.name", is("grapes")));
    }

    @Test
    public void test_that_getEmployeeById_returns_404_when_id_does_not_exist() throws Exception {
        when(_employeeService.getEmployeeById(99L)).thenReturn(Optional.empty());

        _mockMvc.perform(get("/api/employees/99").accept(APPLICATION_JSON))
                .andExpect(status().isNotFound())
                .andExpect(content().string(""));
    }
}
