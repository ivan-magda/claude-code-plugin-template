---
description: Add a hook to a plugin's hooks/hooks.json, with a script under scripts/ when it runs a command
argument-hint: "<EventName> [matcher] [--plugin=<plugin-name>]"
disable-model-invocation: true
---

# Add a hook

Add a `$0` hook to a plugin's `hooks/hooks.json`. Matcher: `$1` (may be empty). The full argument string is: $ARGUMENTS

**Read first:** `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/schemas/hooks-schema.md`. It lists every event, which events take a matcher and what it matches, the handler types, the stdin JSON, exit codes, and copy-ready plugin snippets (section "Patterns for plugins"). Copy JSON from there: this skill's own text can't show the plugin-root placeholder literally, because Claude Code substitutes it in command bodies.

## 1. Find the plugin

Same rules as `/plugin-development:add-skill`: `--plugin=<name>` from a marketplace root, else the current directory if it has `.claude-plugin/plugin.json`, else ask. If none is found, suggest `/plugin-development:init` and stop.

## 2. Check the event and matcher

- `$0` must be one of the event names in the "Hook events" table of `hooks-schema.md`, with exact case (`PostToolUse`, not `postToolUse`). If it isn't, show the closest names and ask. A misspelled event loads without error and never fires (https://code.claude.com/docs/en/plugins/troubleshooting#hook-loads-but-never-fires).
- Matchers apply only to events that list a matcher field in that table; for the rest, omit `matcher`. Tool events match tool names (`Write|Edit`, `Bash`, `mcp__plugin_<plugin>_<server>__.*`). Use `|` for alternatives (https://code.claude.com/docs/en/hooks#matcher-patterns).
- If the user wants something to happen whether or not Claude cooperates, a hook is the right tool. If it needs judgment, consider a `prompt` or `agent` handler instead of a script (https://code.claude.com/docs/en/hooks-guide#prompt-based-hooks).

## 3. Decide what the hook does

Ask, then pick the handler and exit behavior:

| Intent | Event | Handler | Script exits |
| :- | :- | :- | :- |
| Block a risky tool call | `PreToolUse` | `command` | `2` with the reason on stderr, or JSON with `permissionDecision: "deny"` |
| Ask the user to confirm | `PreToolUse` | `command` | JSON with `permissionDecision: "ask"` |
| Format or lint after edits | `PostToolUse` on `Write\|Edit` | `command` | `0` (non-blocking); `2` sends stderr to Claude as feedback |
| Add context at session start | `SessionStart` | `command` | `0`; plain stdout becomes context for Claude, not shown to the user |
| Check a prompt before Claude sees it | `UserPromptSubmit` | `command` or `prompt` | `2` blocks the prompt |
| Keep Claude working until a check passes | `Stop` | `command`, `prompt`, or `agent` | `2` (or `decision: "block"`) makes Claude continue |

Exit code 1 does NOT block; only exit 2 or a JSON decision does (https://code.claude.com/docs/en/hooks#exit-code-output). For `PreToolUse`, `"defer"` exists too, but it works only in non-interactive `-p` runs with a single tool call in the turn; see `hooks-schema.md`.

## 4. Write the files

**`hooks/hooks.json`.** Create it if missing as `{"hooks": {}}`. Then add a matcher group under `hooks.$0`, copying the shape from `hooks-schema.md`:

- The top-level key is `"hooks"`, the same shape as the `hooks` object in `settings.json` (https://code.claude.com/docs/en/plugins/components#hooks). An optional top-level `"description"` is allowed.
- Shell form: the `command` string is the plugin-root placeholder (CLAUDE_PLUGIN_ROOT in `${...}` form) plus `/scripts/<name>.sh`, wrapped in escaped double quotes, exactly as the snippet in `hooks-schema.md` shows. Unquoted, a path with spaces breaks and `claude plugin validate` warns (https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators).
- Exec form is the alternative: `"command": "<interpreter>"` plus an `args` array whose element is the placeholder path (https://code.claude.com/docs/en/hooks#exec-form-and-shell-form).
- Set `timeout` (seconds) when the script may be slow.
- Keep existing entries; append, don't overwrite. If the manifest also has a `hooks` key, both load.

**`scripts/<name>.sh`** (for `command` hooks). Name it for what it does (`block-secrets.sh`, `format-on-save.sh`):

```bash
#!/usr/bin/env bash
# <EventName> hook: <what it does>
set -uo pipefail
command -v jq >/dev/null 2>&1 || exit 0     # don't fail every call if jq is missing

INPUT=$(cat)                                 # the event's JSON arrives on stdin
FILE_PATH=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // empty')

# ... check or act ...

exit 0
```

Then `chmod +x scripts/<name>.sh`. Input fields per event are in `hooks-schema.md` ("Input"). The plugin-root and data-dir variables are also exported to the hook process as environment variables (https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves).

## 5. Test and report

1. `claude plugin validate <plugin-dir>`.
2. Run the script by hand with a sample payload: `printf '%s' '{"tool_name":"Write","tool_input":{"file_path":"/tmp/x"}}' | ./scripts/<name>.sh; echo "exit=$?"`.
3. `claude --debug --plugin-dir <plugin-dir>`, trigger the event, and read the debug log (https://code.claude.com/docs/en/hooks#debug-hooks). Or `/reload-plugins` in a running session first.

Report:

```
Added $0 hook (matcher: <matcher or none>) in hooks/hooks.json
Script: scripts/<name>.sh (executable)
Test: trigger <how>, check the debug log
```
