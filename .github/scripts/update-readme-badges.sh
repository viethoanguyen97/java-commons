#!/usr/bin/env bash
# Rewrite the Java / Spring Boot / Spring Framework badges in README.md between
# the <!-- versions:start --> and <!-- versions:end --> markers. Nothing outside
# the markers is touched.
#
# Usage: .github/scripts/update-readme-badges.sh versions.properties
set -euo pipefail

versions=$1
readme="$(dirname "$0")/../../README.md"

get() {
  local value
  value=$(grep -E "^$1=" "$versions" | head -1 | cut -d= -f2-)
  if [ -z "$value" ]; then
    echo "error: $1 missing from $versions" >&2
    exit 1
  fi
  echo "$value"
}

# shields.io static badge escaping: "-" -> "--", "_" -> "__", " " -> "%20".
escape() {
  printf '%s' "$1" | sed -e 's/-/--/g' -e 's/_/__/g' -e 's/ /%20/g'
}

java=$(escape "$(get java)")
boot=$(escape "$(get spring-boot)")
framework=$(escape "$(get spring-framework)")

badges="[![Java](https://img.shields.io/badge/Java-${java}-orange?logo=openjdk)](pom.xml)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-${boot}-6DB33F?logo=springboot)](pom.xml)
[![Spring Framework](https://img.shields.io/badge/Spring%20Framework-${framework}-6DB33F?logo=spring)](pom.xml)"

if ! grep -q '<!-- versions:start -->' "$readme" || ! grep -q '<!-- versions:end -->' "$readme"; then
  echo "error: version markers not found in README.md" >&2
  exit 1
fi

tmp=$(mktemp)
BADGES="$badges" awk '
  /<!-- versions:start -->/ { print; print ENVIRON["BADGES"]; skip = 1; next }
  /<!-- versions:end -->/   { skip = 0 }
  !skip
' "$readme" > "$tmp"
mv "$tmp" "$readme"
