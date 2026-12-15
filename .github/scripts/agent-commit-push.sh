#!/usr/bin/env bash
# Commit what an agent changed in the working tree and push it to <branch>.
# Refuses changes to protected paths (.github/, .claude/): agents must not edit their own
# workflows, hooks or instructions. Writes pushed=true|false to $GITHUB_OUTPUT.
#
# Usage: PUSH_TOKEN=... REPO=owner/name agent-commit-push.sh <branch> <message-file>
# The checkout must use persist-credentials: false, so the agent step never had a token in
# .git/config; this script pushes with PUSH_TOKEN explicitly.
#
# COMMIT_ONLY=true (the local work-issue skill): commit with your own git identity, do not push.
set -euo pipefail
branch=$1
message_file=$2
out=${GITHUB_OUTPUT:-/dev/null}

changed=$(git status --porcelain --untracked-files=all | cut -c4- | sed 's/.* -> //')
if [ -z "$changed" ]; then
  echo "No changes to commit."
  echo "pushed=false" >> "$out"
  exit 0
fi

protected=$(grep -E '^(\.github/|\.claude/)' <<< "$changed" || true)
if [ -n "$protected" ]; then
  echo "::error::Agent changed protected paths; nothing is pushed:"
  echo "$protected"
  exit 1
fi

if [ "${COMMIT_ONLY:-false}" != "true" ]; then
  git config user.name "github-actions[bot]"
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
fi
git add -A
if [ -s "$message_file" ]; then
  git commit -q -F "$message_file"
else
  git commit -q -m "chore: agent changes on $branch"
fi
if [ "${COMMIT_ONLY:-false}" = "true" ]; then
  echo "Committed $(git rev-parse --short HEAD) on $branch, not pushed."
  echo "pushed=false" >> "$out"
  exit 0
fi
git push -q "https://x-access-token:${PUSH_TOKEN}@github.com/${REPO}.git" "HEAD:refs/heads/$branch"
echo "Pushed $(git rev-parse --short HEAD) to $branch:"
git show --stat --oneline HEAD | head -40
echo "pushed=true" >> "$out"
