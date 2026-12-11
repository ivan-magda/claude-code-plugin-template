#!/usr/bin/env bash
# validate-plugin.sh: PostToolUse hook (Write|Edit). After Claude edits a plugin or
# marketplace file, run the official validator on the enclosing plugin or marketplace
# and report problems back to Claude.
#
# Never blocks a write: PostToolUse runs after the tool has already succeeded.
# Exit codes (https://code.claude.com/docs/en/hooks#exit-code-output):
#   0 = nothing to report
#   2 = validation failed; stderr is shown to Claude so it can fix the file
# Missing jq or claude: skip quietly rather than fail every edit.

set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

FILE_PATH=$(jq -r '.tool_input.file_path // empty' 2>/dev/null) || exit 0
[ -n "$FILE_PATH" ] || exit 0
# On Windows the path arrives with backslashes, even under Git Bash.
# https://code.claude.com/docs/en/hooks#pretooluse-input
FILE_PATH=${FILE_PATH//\\//}

# Only react to files that affect how a plugin or marketplace loads.
case "$FILE_PATH" in
  */.claude-plugin/plugin.json | */.claude-plugin/marketplace.json | \
  */hooks/hooks.json | */.mcp.json | */.lsp.json | \
  */SKILL.md | */agents/*.md | */commands/*.md) ;;
  *) exit 0 ;;
esac

# Walk up from the edited file to the nearest plugin or marketplace root.
DIR=$(dirname "$FILE_PATH")
ROOT=""
while [ -n "$DIR" ] && [ "$DIR" != "/" ] && [ "$DIR" != "." ]; do
  if [ -f "$DIR/.claude-plugin/plugin.json" ] || [ -f "$DIR/.claude-plugin/marketplace.json" ]; then
    ROOT="$DIR"
    break
  fi
  DIR=$(dirname "$DIR")
done
[ -n "$ROOT" ] || exit 0

if command -v claude >/dev/null 2>&1; then
  if ! OUTPUT=$(claude plugin validate "$ROOT" 2>&1); then
    {
      printf 'claude plugin validate %s failed after editing %s:\n\n' "$ROOT" "$FILE_PATH"
      printf '%s\n' "$OUTPUT" | grep -E '✘|❯|rror|Validation failed' | head -40
      printf '\nFix the errors above, or run /plugin-development:validate for a full report.\n'
    } >&2
    exit 2
  fi
  exit 0
fi

# Fallback without the claude CLI: at least catch invalid JSON.
case "$FILE_PATH" in
  *.json)
    if ! ERR=$(jq empty "$FILE_PATH" 2>&1); then
      printf 'Invalid JSON in %s:\n%s\n' "$FILE_PATH" "$ERR" >&2
      exit 2
    fi
    ;;
esac
exit 0
