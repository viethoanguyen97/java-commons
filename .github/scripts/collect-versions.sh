#!/usr/bin/env bash
# Print the dependency versions documented in README.md and CLAUDE.md as
# key=value lines. Versions managed by the Spring Boot BOM are read from the
# resolved dependency list, so they match what the build actually uses.
#
# Usage: .github/scripts/collect-versions.sh > versions.properties
set -euo pipefail
cd "$(dirname "$0")/../.."

deps_file=$(mktemp)
trap 'rm -f "$deps_file"' EXIT

# A relative outputFile is resolved per module, so each module writes its own
# target/dependency-list.txt; appendOutput into one shared file keeps only the last module.
# architecture-tests is left out: it depends on the sibling modules' jars, which this run does not
# build, and its own test dependencies are not documented anyway.
mvn -B -q dependency:list -pl '!architecture-tests' -DoutputFile=target/dependency-list.txt >&2
cat ./*/target/dependency-list.txt > "$deps_file"

# Value of a property defined in the root pom.xml.
prop() {
  mvn -B -q -N help:evaluate -Dexpression="$1" -DforceStdout
}

# Resolved version of groupId:artifactId. Lines look like
#   org.springframework:spring-core:jar:7.0.1:compile -- module spring.core
# so the version is the second-to-last colon field once the module suffix is gone.
dep() {
  grep -E "^[[:space:]]*$1:" "$deps_file" | head -1 | sed -E 's/ -- .*//; s/[[:space:]]+$//' \
    | awk -F: '{ print $(NF-1) }' || true
}

emit() {
  local key=$1 value=$2
  if [ -z "$value" ]; then
    echo "warning: no version found for $key; leaving it out" >&2
    return
  fi
  echo "$key=$value"
}

emit java                "$(prop java.compiler.release)"
emit spring-boot         "$(prop spring.boot.version)"
emit spring-framework    "$(dep org.springframework:spring-core)"
emit spring-security     "$(dep org.springframework.security:spring-security-core)"
emit spring-data-jpa     "$(dep org.springframework.data:spring-data-jpa)"
emit spring-kafka        "$(dep org.springframework.kafka:spring-kafka)"
emit spring-batch        "$(dep org.springframework.batch:spring-batch-core)"
emit spring-graphql      "$(dep org.springframework.graphql:spring-graphql)"
emit hibernate           "$(dep org.hibernate.orm:hibernate-core)"
emit h2                  "$(dep com.h2database:h2)"
emit jackson             "$(dep com.fasterxml.jackson.core:jackson-core)"
emit gson                "$(dep com.google.code.gson:gson)"
emit guava               "$(dep com.google.guava:guava)"
emit kryo                "$(dep com.esotericsoftware:kryo)"
emit barcode4j           "$(dep net.sf.barcode4j:barcode4j)"
emit zxing               "$(dep com.google.zxing:core)"
emit commons-codec       "$(dep commons-codec:commons-codec)"
emit commons-lang3       "$(dep org.apache.commons:commons-lang3)"
emit elasticsearch-java  "$(dep co.elastic.clients:elasticsearch-java)"
emit junit-jupiter       "$(dep org.junit.jupiter:junit-jupiter-api)"
emit mockito             "$(dep org.mockito:mockito-core)"
emit assertj             "$(dep org.assertj:assertj-core)"
emit hamcrest            "$(dep org.hamcrest:hamcrest)"
emit awaitility          "$(dep org.awaitility:awaitility)"
emit elasticsearch-ci-image "$(grep -oE 'image: elasticsearch:[^[:space:]]+' .github/workflows/ci.yml | head -1 | cut -d: -f3)"
