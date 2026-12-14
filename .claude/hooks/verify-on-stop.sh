#!/usr/bin/env bash
# Stop hook: the "definition of done" gate. Before Claude may end its turn with Java or POM changes
# on the branch, this formats the changed modules and runs their unit tests plus the architecture
# rules. On failure it exits 2, which sends the output back to Claude and keeps it working.
#
# - Scope: modules changed since the branch left origin/master, committed or not.
# - Integration tests are NOT run here (they need Docker); CI runs them.
# - A passing state is cached by diff hash in .claude/.verify-cache, so an unchanged tree is not
#   tested twice.
# - JDK: uses $JAVA_HOME. The build needs JDK 25; set JAVA_HOME in .claude/settings.local.json
#   ("env") if your default JDK is older.
set -uo pipefail

input=$(cat)
# A Stop hook that already blocked once runs with stop_hook_active=true. Let Claude stop then,
# so a test it cannot fix does not trap it in a loop; the failure was already reported.
if printf '%s' "$input" | grep -q '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then
  exit 0
fi

root="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}"
cd "$root" || exit 0

base=$(git merge-base HEAD origin/master 2>/dev/null || git rev-parse HEAD)
changed=$( { git diff --name-only "$base" 2>/dev/null; git ls-files --others --exclude-standard; } | sort -u)

relevant=$(printf '%s\n' "$changed" | grep -E '(\.java|pom\.xml)$' || true)
[ -z "$relevant" ] && exit 0

cache=".claude/.verify-cache"
state=$( { git diff "$base" 2>/dev/null; printf '%s\n' "$relevant" | while read -r f; do [ -f "$f" ] && sha1sum "$f"; done; } | sha1sum | cut -d' ' -f1)
[ -f "$cache" ] && [ "$(cat "$cache")" = "$state" ] && exit 0

# Root pom.xml changed: build every module. Otherwise: the top-level folders that are modules.
if printf '%s\n' "$relevant" | grep -qx 'pom.xml'; then
  modules=""
else
  modules=$(printf '%s\n' "$relevant" | cut -d/ -f1 | sort -u | while read -r m; do [ -f "$m/pom.xml" ] && echo "$m"; done | paste -sd, -)
fi

# The build targets <java.compiler.release> from the root pom. Use JAVA_HOME if it is new enough,
# else look for a matching JDK in the usual places. A wrong JDK is an environment problem, not a
# code problem: warn and let Claude stop instead of sending it to "fix" tests that are fine.
required=$(sed -n 's:.*<java.compiler.release>\([0-9]*\)</java.compiler.release>.*:\1:p' pom.xml | head -1)
java_major() { "$1/bin/java" -version 2>&1 | head -1 | sed -E 's/.*version "([0-9]+).*/\1/'; }
if [ -n "$required" ]; then
  current=0
  if [ -n "${JAVA_HOME:-}" ]; then
    jh=$(cygpath -u "$JAVA_HOME" 2>/dev/null || echo "$JAVA_HOME")
    current=$(java_major "$jh" 2>/dev/null || echo 0)
  fi
  if ! [ "${current:-0}" -ge "$required" ] 2>/dev/null; then
    found=""
    for d in "$HOME"/.jdks/* /usr/lib/jvm/* /Library/Java/JavaVirtualMachines/*/Contents/Home \
             "/c/Program Files/Java"/* "/c/Program Files/Eclipse Adoptium"/* "/c/Program Files/Microsoft"/jdk-*; do
      [ -e "$d/bin/java" ] || [ -e "$d/bin/java.exe" ] || continue
      if [ "$(java_major "$d" 2>/dev/null)" -ge "$required" ] 2>/dev/null; then found="$d"; break; fi
    done
    if [ -z "$found" ]; then
      echo "verify-on-stop: skipped, no JDK $required+ found (JAVA_HOME=${JAVA_HOME:-unset}). Set JAVA_HOME in .claude/settings.local.json." >&2
      exit 0
    fi
    export JAVA_HOME="$found"
  fi
fi

pl_args=()
if [ -n "$modules" ]; then
  pl_args=(-pl "$modules,architecture-tests" -am)
fi

log=$(mktemp)
if ! mvn -q -B spotless:apply "${pl_args[@]}" >"$log" 2>&1; then
  { echo "verify-on-stop: mvn spotless:apply failed:"; tail -40 "$log"; } >&2
  rm -f "$log"; exit 2
fi

if ! mvn -q -B test "${pl_args[@]}" '-Dtest=**/*UnitTest' -Dsurefire.failIfNoSpecifiedTests=false >"$log" 2>&1; then
  {
    echo "verify-on-stop: unit tests or architecture rules fail for modules: ${modules:-all}"
    echo "Fix them before finishing. Failing tests and errors:"
    grep -E 'Tests run:.*(Failures: [1-9]|Errors: [1-9])|<<< (FAILURE|ERROR)|^\[ERROR\]|Architecture Violation|was violated|does not|expected' "$log" \
      | grep -vE '^\[ERROR\] *$|^\[ERROR\][[:space:]]+at | INFO |Help 1|-[eX] switch|following articles|resume the build|mvn <args>|dump files|surefire-reports for' \
      | head -60
  } >&2
  rm -f "$log"; exit 2
fi

rm -f "$log"
mkdir -p .claude && echo "$state" > "$cache"
exit 0
