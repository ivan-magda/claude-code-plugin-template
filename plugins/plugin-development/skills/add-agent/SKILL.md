---
description: Add a subagent (agents/[name].md) to a plugin with only the frontmatter fields plugin agents support
argument-hint: "<agent-name> \"<what it does and when to delegate to it>\" [--plugin=<plugin-name>]"
disable-model-invocation: true
---

# Add an agent

Create `agents/$0.md` in a plugin.

Arguments: `$0` is the agent name, `$1` the description. The full argument string is: $ARGUMENTS

Field reference: `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/schemas/skill-agent-frontmatter.md` (section "Agent frontmatter"). Template: `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/templates/agent-template.md`.

## 1. Find the plugin

Same rules as `/plugin-development:add-skill`: `--plugin=<name>` from a marketplace root, else the current directory if it has `.claude-plugin/plugin.json`, else ask. If none is found, suggest `/plugin-development:init` and stop.

## 2. Check the name

- `name` is required: at most 256 characters, no `:`, and it can't start with `-`. Use a kebab-case role noun such as `code-reviewer` (https://code.claude.com/docs/en/sub-agents#frontmatter-reference).
- In the plugin it is addressed as `<plugin-name>:$0`; a subfolder under `agents/` adds a segment (https://code.claude.com/docs/en/plugins/components#organize-agents-in-subfolders).
- If `agents/$0.md` exists, stop and ask.
- If `plugin.json` sets an `agents` key, the default `agents/` folder is NOT scanned, and the key accepts `.md` files only. Add the new file's path to that list too (https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location).

## 3. Ask about the agent's shape

- **Should Claude delegate to it automatically?** Put the trigger in `description`, e.g. "Use proactively after editing SQL migrations." Claude delegates based on `description`, not the body (https://code.claude.com/docs/en/sub-agents#understand-automatic-delegation).
- **Tools.** Read-only searcher: `tools: Read, Grep, Glob` (leave out `Bash`). Needs to run commands: add `Bash`. Omit `tools` to inherit everything available to subagents. To exclude a few, use `disallowedTools` (https://code.claude.com/docs/en/sub-agents#restrict-which-tools-a-subagent-can-use).
- **Model.** `sonnet`, `opus`, `haiku`, `fable`, a full model ID, or `inherit`. Leave it out to use the default resolution (https://code.claude.com/docs/en/sub-agents#choose-a-model).
- Optional fields plugin agents support: `effort`, `maxTurns`, `autoCompactWindow`, `skills`, `memory`, `background`, `omitClaudeMd`, `isolation` (`worktree` only), `color`, and `experimental.cacheTtl`.

Plugin agents IGNORE `permissionMode`, `hooks`, `mcpServers`, and `initialPrompt` (https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents). If the user wants any of these:

- hooks: add them to the plugin's `hooks/hooks.json` with `/plugin-development:add-hook` (they then apply whenever the plugin is enabled, not only inside this agent);
- MCP servers: add them to the plugin's `.mcp.json`;
- a permission mode: not possible from a plugin. Users can copy the agent into `.claude/agents/` to set one.

## 4. Write `agents/$0.md`

```markdown
---
name: $0
description: >-
  $1
tools: Read, Grep, Glob
model: sonnet
---

You are a <role> specializing in <domain>.

When invoked:
1. <what to read or check first>
2. <how to evaluate it>
3. <what to produce>

Return a concise report: critical issues, warnings, suggestions, each with file:line.
```

The body is the agent's whole system prompt (it doesn't get the Claude Code system prompt), so make it self-contained (https://code.claude.com/docs/en/sub-agents#write-subagent-files).

## 5. Validate and report

Run `claude plugin validate <plugin-dir>`, then report:

```
Created agents/$0.md  ->  <plugin-name>:$0

Next:
  1. Fill in the system prompt
  2. /reload-plugins (or claude --plugin-dir <plugin-dir>)
  3. Ask Claude to use it by name, or mention @agent-<plugin-name>:$0
```
