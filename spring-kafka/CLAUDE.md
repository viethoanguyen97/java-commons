# spring-kafka

Kafka producer and consumer examples with JSON (Jackson) payloads.

- `KafkaProducerConfiguration`, `KafkaConsumerConfiguration`, `KafkaTopicConfiguration` read the
  broker address from `kafka.bootstrapAddress` (not Boot's `spring.kafka.*`: this module configures Kafka by hand).
- `KafkaProducer` / `KafkaConsumer` — string messages: plain, partitioned, filtered, with headers.
- `GreetingKafkaProducer` / `GreetingKafkaConsumer` — `Greeting` objects as JSON. The consumer keeps
  what it received (`getReceivedGreetings()`) so tests can check it.
- Listeners without a `containerFactory` use the bean named `kafkaListenerContainerFactory`.

## Tests

`GreetingKafkaIntegrationTest` starts a broker with Testcontainers (`apache/kafka`) and sets
`kafka.bootstrapAddress` through `@DynamicPropertySource`. Docker must be running. Assert on
consumers with Awaitility, never `Thread.sleep`.

## Pitfalls

- `KafkaTemplate.send()` returns `CompletableFuture`; `ListenableFuture` is gone.
- Consumer configs take **Deserializer** classes (`StringDeserializer`), producer configs **Serializer** classes.
- A deserializer *instance* goes to the `DefaultKafkaConsumerFactory` constructor, not into the config map.
- JSON payload classes need a no-arg constructor. The `Greeting` deserializer ignores type headers
  (`useHeadersIfPresent=false`), so no trusted-packages setup is needed.
- Consumers read from `earliest`, so a test that sends before the listener is assigned still sees the message.
