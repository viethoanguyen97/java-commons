# spring-graphql

GraphQL API on Spring Boot's native GraphQL support. Schemas are in `src/main/resources/graphql/`:
`blog.graphqls` (Post/Author), `vehicle.graphqls` (Vehicle), `actions.graphqls`.

Resolvers are `@Controller` beans in `resolver/` using Spring's annotations:
- `@QueryMapping` for query fields, `@MutationMapping` for mutation fields
- `@SchemaMapping(typeName = "...")` for type-level field resolvers
- `@Argument` to bind GraphQL arguments to method parameters

Do not use the old graphql-java-kickstart interface style (`GraphQLQueryResolver` etc.).

GraphiQL runs at `http://localhost:8080/graphiql` when the app runs locally (`spring.graphql.graphiql.enabled=true`).
