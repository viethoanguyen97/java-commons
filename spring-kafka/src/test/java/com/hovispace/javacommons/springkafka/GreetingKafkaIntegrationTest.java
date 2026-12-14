package com.hovispace.javacommons.springkafka;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import static org.awaitility.Awaitility.await;

import com.hovispace.javacommons.springkafka.consumer.GreetingKafkaConsumer;
import com.hovispace.javacommons.springkafka.entity.Greeting;
import com.hovispace.javacommons.springkafka.producer.GreetingKafkaProducer;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.kafka.KafkaContainer;

/**
 * Round trip through a real broker: GreetingKafkaProducer sends JSON, GreetingKafkaConsumer reads it back.
 * Needs a running Docker daemon.
 */
@Testcontainers
@SpringBootTest(classes = SpringKafkaApplication.class)
public class GreetingKafkaIntegrationTest {

    @Container
    private static final KafkaContainer KAFKA = new KafkaContainer("apache/kafka:4.0.0");

    @DynamicPropertySource
    static void kafkaProperties(DynamicPropertyRegistry registry) {
        registry.add("kafka.bootstrapAddress", KAFKA::getBootstrapServers);
    }

    @Autowired
    private GreetingKafkaProducer _greetingKafkaProducer;

    @Autowired
    private GreetingKafkaConsumer _greetingKafkaConsumer;

    @Test
    public void test_that_sent_greeting_is_received_by_consumer() {
        _greetingKafkaProducer.sendMessage("greeting", new Greeting("Hello", "Grapes"));

        await().atMost(Duration.ofSeconds(30))
                .untilAsserted(() -> assertThat(_greetingKafkaConsumer.getReceivedGreetings())
                        .extracting(Greeting::getName, Greeting::getMessage)
                        .contains(tuple("Grapes", "Hello")));
    }
}
