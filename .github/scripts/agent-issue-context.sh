#!/usr/bin/env bash
# Print one issue with its labels and comments as Markdown, for an agent to read from a file.
# Usage: GH_TOKEN=... COMMENTS_BY="<login> ..." agent-issue-context.sh <issue-number>
#        (repo from $REPO or the current checkout)
#
# COMMENTS_BY (required): only comments by these logins are printed. Anyone can comment on a public
# issue, and a stranger's comment could pose as instructions or as the approved plan.
# Workflow comments are by "github-actions[bot]"; no user can have a login with brackets.
set -euo pipefail
issue=$1
export COMMENTS_BY=${COMMENTS_BY:?"set COMMENTS_BY to the logins whose comments the agent may read"}
repo=${REPO:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}

gh issue view "$issue" --repo "$repo" --json number,title,body,labels,author --jq '
  "# Issue #\(.number): \(.title)\n\n"
  + "Author: \(.author.login)  \nLabels: \([.labels[].name] | join(", "))\n\n"
  + "## Body\n\n\(.body)\n\n"
  + "## Comments (oldest first)\n"
'
gh api --paginate "repos/$repo/issues/$issue/comments" --jq '
  (env.COMMENTS_BY | split(" ")) as $by
  | .[] | .user.login as $login | select($by | index($login))
  | "### \($login) at \(.created_at)\n\n\(.body)\n"
'
