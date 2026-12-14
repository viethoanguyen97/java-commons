#!/usr/bin/env bash
# Create or update the labels listed in .github/labels.txt. Labels not listed are left alone.
# Usage: GH_TOKEN=... .github/scripts/sync-labels.sh [owner/repo]
set -euo pipefail
cd "$(dirname "$0")/../.."

repo_args=()
[ $# -ge 1 ] && repo_args=(--repo "$1")

grep -vE '^[[:space:]]*(#|$)' .github/labels.txt | while IFS='|' read -r name color description; do
  gh label create "$name" --color "$color" --description "$description" --force "${repo_args[@]}" >/dev/null
  echo "synced: $name"
done
