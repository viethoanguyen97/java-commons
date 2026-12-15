#!/usr/bin/env bash
# Local version of the agent workflow: issue -> triage -> plan -> (you approve) -> implement ->
# checks -> review -> PR. Same agents, models and tool limits as .github/workflows/agent-*.yml;
# when you change a prompt, model or tool rule there, change it here too.
#
# Each issue gets its own git worktree next to the repository (../<repo>-worktrees/<id>) on
# branch agent/<id>, so your checkout is never touched. Results are in <worktree>/.agent/.
# Nothing reaches GitHub before "pr".
#
# Usage: work-issue.sh <command> <id>     (the work-issue skill runs these in order)
#   start <number>     take an existing GitHub issue (read only); prints the id
#   start -            take a typed issue from stdin: first line title, rest body; prints the id
#   note <id>          add an owner answer or feedback from stdin, then run the stage again
#   triage <id>        Haiku   -> .agent/triage.json
#   plan <id>          Opus    -> .agent/plan.md, ADR
#   implement <id>     Sonnet  -> code, tests, docs; committed, not pushed
#   check <id>         spotless:check, unit and integration tests (without Docker: not those that need it)
#   review <id>        three reviewers (Sonnet) -> .agent/review.md
#   pr <id>            push the branch and open the PR
#   list               issues in progress on this machine
#   clean <id>         remove the worktree and the local branch
# Exit codes: 0 ok, 1 error, 3 an agent needs you (questions, or blocked).
set -euo pipefail

root=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)
# Called from inside a worktree: use the main checkout.
root=$(cd "$root" && cd "$(git rev-parse --git-common-dir)/.." && pwd)
worktrees="$(dirname "$root")/$(basename "$root")-worktrees"

die() { echo "work-issue: $*" >&2; exit 1; }
needs_you() { echo "work-issue: $*" >&2; exit 3; }

use() {
  id=${1:-}
  [ -n "$id" ] || die "missing <id> (see: work-issue.sh list)"
  [[ "$id" =~ ^[a-z0-9-]+$ ]] || die "invalid id '$id'"
  dir="$worktrees/$id"; branch="agent/$id"
  [ -d "$dir/.agent" ] || die "no local work for '$id' (see: work-issue.sh list)"
  number=""; [[ "$id" =~ ^issue-([0-9]+)$ ]] && number=${BASH_REMATCH[1]}
  cd "$dir"
}

# The build needs the JDK from your personal settings when this runs in a plain terminal.
use_jdk() {
  local jdk
  jdk=$(node -e 'try{process.stdout.write(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).env.JAVA_HOME||"")}catch{}' \
    "$root/.claude/settings.local.json")
  if [ -n "$jdk" ]; then export JAVA_HOME="$jdk"; fi
}

docker_runs() { docker info > /dev/null 2>&1; }

# run_agent <name> <model> <max-turns> <allowed> <disallowed> <prompt>
# Project settings only, no personal settings, plugins or MCP servers: what the cloud run sees.
# Agents read only the worktree: a plain "Read" rule would cover every file of your user account.
run_agent() {
  local log=".agent/run-$1.json"
  echo "== $1 ($2) is working ..." >&2
  env -u GH_TOKEN -u GITHUB_TOKEN CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1 \
    claude -p "$6" --model "$2" --max-turns "$3" --permission-mode default \
    --allowedTools "$4" --disallowedTools "$5" \
    --setting-sources project --strict-mcp-config --output-format json \
    < /dev/null > "$log" 2> "$log.err" || { tail -5 "$log.err" >&2; echo "   $1 exited with an error; see $PWD/$log" >&2; }
  node -e '
    try {
      const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
      const denied = (r.permission_denials || []).map((d) => d.tool_name).join(", ");
      console.error(`   ${process.argv[2]}: ${r.subtype}, ${r.num_turns} turns, ${Math.round(r.duration_ms / 1000)} s` + (denied ? `, denied: ${denied}` : ""));
    } catch { console.error(`   ${process.argv[2]}: no readable result`); }' "$log" "$1"
}

add_comment() { printf '\n### %s at %s\n\n%s\n' "$1" "$(date -u +%FT%TZ)" "$2" >> .agent/issue.md; }

issue_prompt() {
  if [ -n "$number" ]; then
    echo "Issue #$number with its comments is in .agent/issue.md."
  else
    echo "The issue with its comments is in .agent/issue.md. It was typed locally and has no GitHub"
    echo "number: use its title instead of #<issue>, and write no 'Refs #' or 'Closes #' line."
  fi
}

cmd_start() {
  local source=${1:-} text title slug
  [ -n "$source" ] || die "start needs an issue number, or - to read the issue from stdin"
  git -C "$root" fetch -q origin master

  if [ "$source" = "-" ]; then
    text=$(tr -d '\r' | sed '/[^[:space:]]/,$!d')
    title=$(head -1 <<< "$text" | sed 's/^#* *//; s/[[:space:]]*$//')
    [ -n "$title" ] || die "the issue is empty; the first line is the title"
    slug=$(tr '[:upper:]' '[:lower:]' <<< "$title" | sed 's/[^a-z0-9]\{1,\}/-/g; s/^-//' | sed 's/-$//')
    # Short, cut at a word: the id is in every path, and Windows limits path length.
    [ "${#slug}" -le 30 ] || slug=$(cut -c1-31 <<< "$slug" | sed 's/-[^-]*$//')
    id="local-${slug:-issue}"
  else
    [[ "$source" =~ ^[0-9]+$ ]] || die "'$source' is not an issue number"
    id="issue-$source"
    local labels owner author
    owner=$(cd "$root" && gh repo view --json owner --jq .owner.login) || die "cannot read the repository owner"
    author=$(cd "$root" && gh issue view "$source" --json author --jq .author.login) || die "cannot read issue #$source"
    # Others can hide text in their issue (HTML comments), and here the agents' code runs under your account.
    [ -n "$owner" ] && [ "$author" = "$owner" ] \
      || die "issue #$source was written by '$author', not by the repository owner. Describe the work in your own words instead: start -"
    labels=$(cd "$root" && gh issue view "$source" --json state,labels \
      --jq 'if .state != "OPEN" then "closed" else ([.labels[].name | select(startswith("agent:"))] | join(", ")) end')
    [ "$labels" != "closed" ] || die "issue #$source is closed"
    [ -z "$labels" ] || die "issue #$source is already in the cloud workflow ($labels). Remove that label to work on it locally."
  fi

  dir="$worktrees/$id"; branch="agent/$id"
  [ ! -e "$dir" ] || die "'$id' already exists in $dir. Continue it, or remove it with: clean $id"
  if git -C "$root" ls-remote --exit-code --heads origin "$branch" > /dev/null; then
    die "branch $branch already exists on GitHub"
  fi
  # Fetch the issue first: if that fails, no half-created worktree is left behind.
  # Only the owner's comments: anyone can comment on a public issue, and here the agents' code runs
  # under your user account.
  local context=""
  if [ "$source" != "-" ]; then
    context=$(cd "$root" && COMMENTS_BY="$owner" bash .github/scripts/agent-issue-context.sh "$source") || die "cannot read issue #$source"
    [ -n "$context" ] || die "issue #$source came back empty"
  fi
  mkdir -p "$worktrees"
  git -C "$root" worktree add -q --no-track -b "$branch" "$dir" origin/master
  mkdir -p "$dir/.agent"
  if [ "$source" = "-" ]; then
    printf '%s\n' "$title" > "$dir/.agent/title"
    tail -n +2 <<< "$text" | sed '/[^[:space:]]/,$!d' > "$dir/.agent/body.md"
    {
      printf '# Issue: %s\n\nAuthor: repository owner (typed locally)\n\n## Body\n\n' "$title"
      cat "$dir/.agent/body.md"
      printf '\n## Comments (oldest first)\n'
    } > "$dir/.agent/issue.md"
  else
    printf '%s\n' "$context" > "$dir/.agent/issue.md"
  fi
  echo "$id"
}

cmd_note() {
  use "$@"
  local text; text=$(cat)
  [ -n "$text" ] || die "nothing on stdin"
  add_comment "repository owner" "$text"
}

cmd_triage() {
  use "$@"; rm -f .agent/triage.json
  run_agent triage haiku 20 "Read(./**),Edit(.agent/triage.json)" "Bash,PowerShell,Edit,WebFetch,WebSearch" \
    "Act as the triage agent defined in .claude/agents/triage.md; follow it exactly.
$(issue_prompt)
Write your result to .agent/triage.json."
  node -e '
    const t = JSON.parse(require("fs").readFileSync(".agent/triage.json", "utf8"));
    for (const k of ["decision", "type", "modules", "size", "summary"]) if (!t[k]) throw new Error("missing " + k);
    const out = [`decision: ${t.decision} | type: ${t.type} | size: ${t.size} | modules: ${t.modules.join(", ")}`, "", t.summary];
    if (t.notes) out.push("", "Notes for the architect: " + t.notes);
    if (t.questions?.length) out.push("", "Questions:", ...t.questions.map((q) => "- " + q));
    console.log(out.join("\n"));' > .agent/triage.md 2> .agent/triage.err || die "triage gave no valid result; see $dir/.agent/"
  add_comment "triage agent" "<!-- agent-triage -->
$(cat .agent/triage.md)"
  cat .agent/triage.md
  grep -q '^decision: ready' .agent/triage.md || needs_you "triage is not 'ready': answer its questions with 'note' and run triage again, or drop the issue with 'clean'"
}

cmd_plan() {
  use "$@"
  # A new plan replaces the old one, its ADR included.
  rm -f .agent/plan.md .agent/plan-status
  if [ -f .agent/adr-commit ]; then
    [ "$(git rev-parse HEAD)" = "$(cat .agent/adr-commit)" ] || die "implementation already started; cannot plan again"
    git reset -q --keep HEAD~1; rm -f .agent/adr-commit
  fi
  run_agent architect opus 40 \
    "Read(./**),WebSearch,WebFetch,Edit(docs/adr/**),Edit(.agent/plan.md),Edit(.agent/plan-status)" "Bash,PowerShell" \
    "Act as the architect agent defined in .claude/agents/architect.md; follow it exactly.
$(issue_prompt)
They include the triage result and any owner feedback."
  [ -s .agent/plan.md ] || die "the architect wrote no plan; see $dir/.agent/run-architect.json"

  local bad
  bad=$(git status --porcelain --untracked-files=all | cut -c4- | grep -vE '^docs/adr/' || true)
  [ -z "$bad" ] || die "the architect changed files outside docs/adr/: $bad"
  if [ -n "$(git status --porcelain docs/adr)" ]; then
    git add docs/adr
    git commit -q -m "docs(adr): plan for ${number:+#}${number:-$(cat .agent/title)}"
    git rev-parse HEAD > .agent/adr-commit
  fi
  add_comment "architect agent" "<!-- agent-plan -->
$(cat .agent/plan.md)"
  cat .agent/plan.md
  if grep -q 'needs-info' .agent/plan-status 2> /dev/null; then
    needs_you "the architect needs your answer: add it with 'note', then run plan again"
  fi
}

cmd_implement() {
  use "$@"
  [ -s .agent/plan.md ] || die "no plan yet; run plan first"
  use_jdk
  rm -f .agent/status .agent/blocked.md .agent/commit-message.txt
  local docker="Docker is running."
  docker_runs || docker="Docker is NOT running on this machine: skip integration tests that need it, and say so in pr-body.md. CI runs them. That alone is not a reason for status blocked."
  run_agent implementer sonnet 120 \
    "Read(./**),Edit(./**),Bash(mvn:*),Bash(git status:*),Bash(git diff:*),Bash(git log:*),Bash(ls:*)" "PowerShell,WebFetch,WebSearch,Bash(gh:*)" \
    "Act as the implementer agent defined in .claude/agents/implementer.md; follow it exactly.
$(issue_prompt)
The plan is approved. If owner comments after the plan ask for changes, make them too.
You are on branch $branch. $docker"
  local status
  status=$(tr -d '[:space:]' < .agent/status 2> /dev/null || echo blocked)
  if [ "$status" != "done" ]; then
    cat .agent/blocked.md 2> /dev/null || true
    needs_you "the implementer is blocked; its work is uncommitted in $dir"
  fi
  # Scripts come from your checkout ($root), not from the worktree an agent worked in.
  COMMIT_ONLY=true bash "$root/.github/scripts/agent-commit-push.sh" "$branch" .agent/commit-message.txt
  # Later corrections add commits; the PR keeps the title of the first one.
  [ -s .agent/pr-title ] || git log -1 --format=%s > .agent/pr-title
}

cmd_check() {
  use "$@"; use_jdk
  local failed=0
  step() {
    local name=$1; shift
    if "$@" > ".agent/check.log" 2>&1; then echo "ok      $name"; else
      echo "FAILED  $name"; failed=1
      grep -E '^\[ERROR\]|<<< (FAILURE|ERROR)|was violated' .agent/check.log | head -20
    fi
  }
  step "spotless:check" mvn -B -q spotless:check
  step "unit tests and architecture rules" mvn -B test '-Dtest=**/*UnitTest' -Dsurefire.failIfNoSpecifiedTests=false
  local need_docker="" skip=()
  if ! docker_runs; then
    need_docker=$(grep -l testcontainers */pom.xml | cut -d/ -f1 | paste -sd' ')
    [ -z "$need_docker" ] || skip=(-pl "!${need_docker// /,!}")
  fi
  # architecture-tests depends on the skipped modules and has no integration tests.
  [ "${#skip[@]}" -eq 0 ] || skip[1]+=",!architecture-tests"
  step "integration tests" mvn -B test "${skip[@]}" '-Dtest=**/*IntegrationTest' -Dsurefire.failIfNoSpecifiedTests=false
  [ -z "$need_docker" ] || echo "skipped integration tests of $need_docker: Docker is not running; CI runs them on the PR"
  return "$failed"
}

cmd_review() {
  use "$@"
  [ -z "$(git status --porcelain)" ] || die "uncommitted changes in $dir"
  git diff origin/master...HEAD > .agent/pr.diff
  [ -s .agent/pr.diff ] || die "nothing to review: no changes compared to origin/master"
  {
    printf '# PR: %s\n\n## Body\n\n' "$(git log -1 --format=%s)"
    cat .agent/pr-body.md 2> /dev/null || true
    printf '\n## Changed files\n\n'; git diff --stat origin/master...HEAD
  } > .agent/pr.md
  local r
  for r in conventions security tests; do
    mkdir -p ".agent/reviews/review-$r"; rm -f ".agent/reviews/review-$r/review.json"
    run_agent "review-$r" sonnet 40 "Read(./**),Edit(.agent/reviews/review-$r/review.json)" "Bash,PowerShell,Edit,WebFetch,WebSearch" \
      "Act as the reviewer defined in .claude/agents/review-$r.md; follow it exactly.
The pull request is in .agent/pr.md and its diff in .agent/pr.diff.
Write your result to .agent/reviews/review-$r/review.json instead of .agent/review.json." &
  done
  wait
  REPO=$(cd "$root" && gh repo view --json nameWithOwner --jq .nameWithOwner) HEAD_SHA=$(git rev-parse HEAD) RUN_URL=local \
    GITHUB_OUTPUT=.agent/review-output \
    node "$root/.github/scripts/render-review.mjs" .agent/reviews conventions security tests | grep -v '^Reviewed `' > .agent/review.md
  cat .agent/review.md
  ! tail -1 .agent/review-output | grep -q '^failed=.' || die "a reviewer gave no valid result; run review again"
}

cmd_pr() {
  use "$@"
  [ -z "$(git status --porcelain)" ] || die "uncommitted changes in $dir"
  [ -n "$(git log origin/master..HEAD --oneline)" ] || die "nothing to push"
  {
    if [ -s .agent/pr-body.md ]; then cat .agent/pr-body.md; fi
    if [ -n "$number" ]; then
      grep -qi "closes #$number\b" .agent/pr-body.md 2> /dev/null || printf '\nCloses #%s\n' "$number"
    else
      printf '\n<details><summary>Issue (typed locally)</summary>\n\n**%s**\n\n' "$(cat .agent/title)"
      cat .agent/body.md
      printf '\n</details>\n'
    fi
    printf '\n---\nImplemented on a local machine with the `work-issue` skill, from a plan the owner approved.\n'
  } > .agent/pr-final.md
  git push -q origin "HEAD:refs/heads/$branch"
  local url
  url=$(gh pr list --head "$branch" --state open --json url --jq '.[0].url // ""')
  if [ -z "$url" ]; then
    url=$(gh pr create --base master --head "$branch" --title "$(cat .agent/pr-title)" \
      --body-file .agent/pr-final.md --label agent-authored)
  fi
  echo "$url"
}

cmd_list() {
  local d stage
  for d in "$worktrees"/*/; do
    [ -d "$d/.agent" ] || continue
    stage="started"
    [ -s "$d/.agent/triage.json" ] && stage="triaged"
    [ -s "$d/.agent/plan.md" ] && stage="planned"
    [ -s "$d/.agent/status" ] && stage="implementation $(tr -d '[:space:]' < "$d/.agent/status")"
    [ -s "$d/.agent/review.md" ] && stage="reviewed"
    [ -s "$d/.agent/pr-final.md" ] && stage="PR opened"
    printf '%-50s %s\n' "$(basename "$d")" "$stage"
  done
}

cmd_clean() {
  use "$@"
  cd "$root"
  # No --force: git refuses while there is uncommitted work, and -d while commits are unpushed.
  git worktree remove "$dir"
  git branch -d "$branch" 2> /dev/null || echo "Kept branch $branch: it has commits that are not merged. Delete it with: git branch -D $branch"
}

command=${1:-}
case "$command" in
  start | note | triage | plan | implement | check | review | pr | list | clean) shift; "cmd_$command" "$@" ;;
  *) sed -n '2,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'; exit 1 ;;
esac
