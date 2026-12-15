package com.hovispace.javacommons.springtesting.service;

import static java.util.Collections.singletonList;
import static org.assertj.core.api.Assertions.assertThat;

import com.hovispace.javacommons.springtesting.entity.Employee;
import com.hovispace.javacommons.springtesting.repository.EmployeeRepository;
import com.hovispace.javacommons.springtesting.service.impl.EmployeeServiceImpl;
import jakarta.annotation.Resource;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.junit.jupiter.SpringJUnitConfig;

@SpringJUnitConfig
public class EmployeeServiceUnitTest {

    @MockitoBean
    private EmployeeRepository _employeeRepository;

    @Resource
    private EmployeeService _employeeService;

    @Test
    public void test_that_getByName_returns_employee_if_name_is_vaid() {
        // arrange
        Employee employee = new Employee("grapes");
        Mockito.when(_employeeRepository.findByName("grapes")).thenReturn(employee);

        // act
        Employee found = _employeeService.getEmployeeByName("grapes");

        // assert
        assertThat(found.getName()).isEqualTo("grapes");
    }

    @Test
    public void test_that_getAllEmployees_returns_all_existed_employee() {
        // arrange
        Employee employee = new Employee("grapes");
        Mockito.when(_employeeRepository.findAll()).thenReturn(singletonList(employee));

        // assert
        assertThat(_employeeService.getAllEmployees()).containsExactly(employee);
    }

    @Test
    public void test_that_getEmployeeById_returns_employee_if_id_exists() {
        Employee employee = new Employee("grapes");
        Mockito.when(_employeeRepository.findById(1L)).thenReturn(Optional.of(employee));

        assertThat(_employeeService.getEmployeeById(1L)).contains(employee);
    }

    @Test
    public void test_that_getEmployeeById_returns_empty_if_id_does_not_exist() {
        Mockito.when(_employeeRepository.findById(99L)).thenReturn(Optional.empty());

        assertThat(_employeeService.getEmployeeById(99L)).isEmpty();
    }

    @TestConfiguration
    static class EmployeeServiceUnitTestContextConfiguration {

        @Bean
        public EmployeeService employeeService(EmployeeRepository employeeRepository) {
            return new EmployeeServiceImpl(employeeRepository);
        }
    }
}
