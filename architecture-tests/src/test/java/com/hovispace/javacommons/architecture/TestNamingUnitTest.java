package com.hovispace.javacommons.architecture;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import org.junit.jupiter.api.Test;

/**
 * Surefire runs only *UnitTest and *IntegrationTest classes. A test class with any other name
 * compiles but never runs, in CI or locally. This test finds such classes in every module.
 */
public class TestNamingUnitTest {

    private static final Pattern TEST_ANNOTATION =
            Pattern.compile("@(Test|ParameterizedTest|RepeatedTest|TestFactory|ArchTest)\\b");

    @Test
    public void test_that_every_test_class_has_a_name_surefire_runs() throws IOException {
        // Surefire runs with the module directory as working directory; the repository root is its parent.
        Path root = Path.of("").toAbsolutePath().getParent();

        List<String> misnamed;
        try (Stream<Path> files = Files.walk(root)) {
            misnamed = files.filter(path -> path.toString().endsWith(".java"))
                    .filter(path -> isUnder(root.relativize(path), "src", "test", "java"))
                    .filter(path -> !root.relativize(path).toString().contains("target"))
                    .filter(TestNamingUnitTest::containsTests)
                    .map(path -> root.relativize(path).toString())
                    .filter(name -> !name.endsWith("UnitTest.java") && !name.endsWith("IntegrationTest.java"))
                    .toList();
        }

        assertThat(misnamed)
                .as("Test classes whose names Surefire skips; rename them to *UnitTest or *IntegrationTest")
                .isEmpty();
    }

    private static boolean isUnder(Path relative, String... segments) {
        String path = relative.toString().replace('\\', '/');
        return path.contains("/" + String.join("/", segments) + "/");
    }

    private static boolean containsTests(Path file) {
        try {
            return TEST_ANNOTATION.matcher(Files.readString(file)).find();
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }
}
