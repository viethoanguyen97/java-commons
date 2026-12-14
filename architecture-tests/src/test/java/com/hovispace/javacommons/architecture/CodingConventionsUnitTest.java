package com.hovispace.javacommons.architecture;

import static com.tngtech.archunit.core.domain.JavaClass.Predicates.simpleNameEndingWith;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.classes;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.fields;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noFields;

import com.tngtech.archunit.base.DescribedPredicate;
import com.tngtech.archunit.core.domain.JavaField;
import com.tngtech.archunit.core.domain.JavaModifier;
import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;

/**
 * The conventions from CLAUDE.md, checked against the production classes of every module.
 * A failure message names the class and the rule; the "because" text says where the rule comes from.
 */
@AnalyzeClasses(packages = "com.hovispace.javacommons", importOptions = ImportOption.DoNotIncludeTests.class)
public class CodingConventionsUnitTest {

    // Data classes are exempt: JPA, Jackson and GraphQL map their field names to columns and properties.
    private static final DescribedPredicate<JavaField> DECLARED_IN_BEHAVIOUR_CLASS =
            new DescribedPredicate<>(
                    "are declared in a class outside entity/model/dto packages, not a record or enum, and not synthetic") {
                @Override
                public boolean test(JavaField field) {
                    String packageName = field.getOwner().getPackageName();
                    return !field.getOwner().isEnum()
                            && !field.getOwner().isAssignableTo(Record.class)
                            && !field.getModifiers().contains(JavaModifier.SYNTHETIC)
                            && !packageName.matches(".*\\.(entity|model|dto)(\\..*)?");
                }
            };

    @ArchTest
    static final ArchRule private_instance_fields_start_with_underscore = fields().that()
            .arePrivate()
            .and()
            .areNotStatic()
            .and(DECLARED_IN_BEHAVIOUR_CLASS)
            .should()
            .haveNameMatching("_.+")
            .because("CLAUDE.md: private instance fields use an underscore prefix, e.g. _employeeRepository");

    @ArchTest
    static final ArchRule jakarta_not_javax = noClasses()
            .should()
            .dependOnClassesThat()
            .resideInAnyPackage(
                    "javax.persistence..",
                    "javax.inject..",
                    "javax.annotation..",
                    "javax.validation..",
                    "javax.servlet..",
                    "javax.transaction..")
            .because("CLAUDE.md: JPA, injection and servlet APIs use the jakarta.* namespace");

    @ArchTest
    static final ArchRule no_field_injection = noFields()
            .should()
            .beAnnotatedWith("org.springframework.beans.factory.annotation.Autowired")
            .because("inject through the constructor, so classes can be built in unit tests without Spring");

    @ArchTest
    static final ArchRule no_enable_batch_processing = noClasses()
            .should()
            .beAnnotatedWith("org.springframework.batch.core.configuration.annotation.EnableBatchProcessing")
            .because("CLAUDE.md: @EnableBatchProcessing switches off Spring Boot's batch auto-configuration");

    @ArchTest
    static final ArchRule configuration_classes_live_in_config_package = classes()
            .that()
            .areAnnotatedWith("org.springframework.context.annotation.Configuration")
            .should()
            .resideInAnyPackage("..config..", "..configuration..")
            .because("CLAUDE.md: @Configuration classes go in a config package");

    @ArchTest
    static final ArchRule rest_controllers_are_named_controller = classes()
            .that()
            .areAnnotatedWith("org.springframework.web.bind.annotation.RestController")
            .should()
            .haveSimpleNameEndingWith("Controller")
            .allowEmptyShould(true)
            .because("CLAUDE.md: controllers are named *Controller");

    @ArchTest
    static final ArchRule service_impls_implement_a_service = classes()
            .that()
            .haveSimpleNameEndingWith("ServiceImpl")
            .should()
            .implement(simpleNameEndingWith("Service"))
            .allowEmptyShould(true)
            .because("CLAUDE.md: *ServiceImpl implements its *Service interface");
}
