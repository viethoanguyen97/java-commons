#!/usr/bin/env bash
# PreToolUse hook for Bash. Blocks git commands an agent must never run on its own.
# Exit 2 blocks the call; the message on stderr goes back to Claude.
# Reads the tool-call JSON on stdin. No jq needed (not present on every machine).
set -uo pipefail

input=$(cat)
# The command as it appears in the JSON (escaped, which is fine for these patterns).
cmd=$(printf '%s' "$input" | sed -n 's/.*"command"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p' | head -1)

block() {
  echo "Blocked by .claude/hooks/guard-bash.sh: $1" >&2
  echo "If this is really needed, stop and ask the user to run it themselves." >&2
  exit 2
}

case "$cmd" in
  *"git push"*)
    case "$cmd" in
      *"--force"*|*" -f "*|*" -f"|*"+refs/"*|*" +"*)
        block "force-push rewrites shared history." ;;
      *" master"*|*":master"*|*" main"*|*":main"*)
        block "push straight to master/main. Push a branch and open a pull request." ;;
    esac
    branch=$(git -C "${CLAUDE_PROJECT_DIR:-.}" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
    if [ "$branch" = "master" ] || [ "$branch" = "main" ]; then
      block "push while on $branch. Create a branch first (git switch -c <type>/<topic>)."
    fi
    ;;
esac

case "$cmd" in
  *"--no-verify"*|*"--no-gpg-sign"*)
    block "skipping git hooks or signing." ;;
  *"git reset --hard"*|*"git clean -f"*|*"git checkout -- ."*|*"git restore ."*)
    block "this discards uncommitted work for good." ;;
esac

exit 0
