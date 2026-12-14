#!/usr/bin/env bash
# Print one issue with its labels and comments as Markdown, for an agent to read from a file.
# Usage: GH_TOKEN=... agent-issue-context.sh <issue-number>   (repo from $REPO or the current checkout)
set -euo pipefail
issue=$1
repo_args=()
[ -n "${REPO:-}" ] && repo_args=(--repo "$REPO")

gh issue view "$issue" "${repo_args[@]}" --json number,title,body,labels,author,comments --jq '
  "# Issue #\(.number): \(.title)\n\n"
  + "Author: \(.author.login)  \nLabels: \([.labels[].name] | join(", "))\n\n"
  + "## Body\n\n\(.body)\n\n"
  + "## Comments (oldest first)\n\n"
  + ([.comments[] | "### \(.author.login) at \(.createdAt)\n\n\(.body)\n"] | join("\n"))
'
