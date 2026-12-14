# elasticsearch

Elasticsearch Java API Client (`co.elastic.clients:elasticsearch-java` + `elasticsearch-rest5-client`).
The old `RestHighLevelClient` is gone.

- `ElasticConfig` builds `ElasticsearchClient` on `Rest5Client` + `Rest5ClientTransport`. The node
  URL comes from `elasticsearch.url` (default `http://localhost:9200`).
- `PersonStore` / `ElasticsearchPersonStore` — document CRUD abstraction over the `Person` model.

## Tests

Integration tests share one Elasticsearch node from `ElasticsearchTestContainer` (Testcontainers,
security off). Each test class registers it:

```java
@DynamicPropertySource
static void elasticsearchProperties(DynamicPropertyRegistry registry) {
    ElasticsearchTestContainer.register(registry);
}
```

Docker must be running. Indexing is near-real-time: assert on searches with Awaitility.

`docker-compose.yml` starts one node plus Kibana (same image as the tests, security off) for running by hand; tests do not use it.
