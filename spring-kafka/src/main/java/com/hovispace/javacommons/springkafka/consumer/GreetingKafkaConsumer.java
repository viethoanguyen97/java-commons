package com.hovispace.javacommons.springkafka.consumer;

import com.hovispace.javacommons.springkafka.entity.Greeting;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Component;

@Component
public class GreetingKafkaConsumer {

    private static final Logger LOGGER = LoggerFactory.getLogger(GreetingKafkaConsumer.class);

    // Keeps every greeting received, so tests can check what arrived.
    private final List<Greeting> _receivedGreetings = new CopyOnWriteArrayList<>();

    @KafkaListener(topics = "greeting", containerFactory = "greetingKafkaListenerContainerFactory")
    public void greetingListener(Greeting greeting) {
        LOGGER.info("Received message: {}, {}", greeting.getName(), greeting.getMessage());
        _receivedGreetings.add(greeting);
    }

    public List<Greeting> getReceivedGreetings() {
        return List.copyOf(_receivedGreetings);
    }
}
