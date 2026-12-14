# Elasticsearch

Examples for the Elasticsearch Java API Client (9.x) against a single node.

## Tests

Integration tests start their own node with Testcontainers; only Docker is needed:

```bash
mvn test -pl elasticsearch -Dtest='**/*IntegrationTest'
```

## Running by hand

`docker-compose.yml` starts one Elasticsearch node and Kibana, with security off (plain HTTP, as
`ElasticConfig` expects):

```bash
docker compose -f elasticsearch/docker-compose.yml up -d
curl http://localhost:9200
```

Kibana is at http://localhost:5601. The client reads the node URL from `elasticsearch.url`
(default `http://localhost:9200`).

## Reference
- [Elasticsearch Java API Client](https://www.elastic.co/docs/reference/elasticsearch/clients/java)
- [Running Elasticsearch with Docker](https://www.elastic.co/docs/deploy-manage/deploy/self-managed/install-elasticsearch-with-docker)
- [Guide to Elasticsearch in Java](https://www.baeldung.com/elasticsearch-java)
