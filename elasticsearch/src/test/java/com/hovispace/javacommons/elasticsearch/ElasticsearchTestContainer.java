package com.hovispace.javacommons.elasticsearch;

import org.springframework.test.context.DynamicPropertyRegistry;
import org.testcontainers.elasticsearch.ElasticsearchContainer;
import org.testcontainers.utility.DockerImageName;

/**
 * One Elasticsearch node shared by every integration test of this module, started on first use.
 * Testcontainers removes it when the JVM exits. Needs a running Docker daemon.
 *
 * Usage in a test class:
 * <pre>
 * &#64;DynamicPropertySource
 * static void elasticsearchProperties(DynamicPropertyRegistry registry) {
 *     ElasticsearchTestContainer.register(registry);
 * }
 * </pre>
 */
public final class ElasticsearchTestContainer {

    private static final DockerImageName IMAGE =
            DockerImageName.parse("docker.elastic.co/elasticsearch/elasticsearch:9.0.1");

    private static final ElasticsearchContainer CONTAINER = new ElasticsearchContainer(IMAGE)
            .withEnv("xpack.security.enabled", "false")
            .withEnv("ES_JAVA_OPTS", "-Xms256m -Xmx256m");

    static {
        CONTAINER.start();
    }

    private ElasticsearchTestContainer() {}

    public static void register(DynamicPropertyRegistry registry) {
        registry.add("elasticsearch.url", () -> "http://" + CONTAINER.getHttpHostAddress());
    }
}
