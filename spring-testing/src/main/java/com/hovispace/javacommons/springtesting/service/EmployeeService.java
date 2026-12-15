package com.hovispace.javacommons.springtesting.service;

import com.hovispace.javacommons.springtesting.entity.Employee;
import java.util.List;
import java.util.Optional;

public interface EmployeeService {

    Employee getEmployeeByName(String name);

    List<Employee> getAllEmployees();

    Optional<Employee> getEmployeeById(Long id);
}
