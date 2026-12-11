---
name: agent-name
description: What this agent does and when Claude should delegate to it. Add "Use proactively after ..." to encourage automatic delegation.
tools: Read, Grep, Glob
model: sonnet
# disallowedTools: Write, Edit      # denylist, applied before tools
# skills: [skill-name]              # preload full skill content at startup
# effort: high                      # low | medium | high | xhigh | max (depends on model)
# maxTurns: 20
# memory: project                   # user | project | local
# isolation: worktree               # only valid value
# color: blue                       # red | blue | green | yellow | purple | orange | pink | cyan
---

<!--
Save as agents/<agent-name>.md. In a plugin it is addressed as <plugin-name>:<agent-name>
(subfolders under agents/ add segments). The body below is the agent's system prompt.

`name` and `description` are required. `model`: sonnet | opus | haiku | fable | a full model ID | inherit.
`tools: Read, Grep, Glob` (no Bash) gives a read-only searcher; adding Bash lets it search and change files
through the shell.

Plugin agents IGNORE permissionMode, hooks, mcpServers, and initialPrompt. Put hooks in hooks/hooks.json
and MCP servers in .mcp.json instead.
Full reference: schemas/skill-agent-frontmatter.md
  https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents
  https://code.claude.com/docs/en/sub-agents#frontmatter-reference
Delete this comment and every commented-out line you don't use.
-->

You are a [role] specializing in [domain].

When invoked:

1. [What to read or examine first]
2. [How to evaluate it]
3. [What to produce]

Rules:

- [Scope limit, e.g. "Do not modify files; report only."]
- [What to do when information is missing]

Return a concise report to the main conversation:

- **Critical** (must fix): [file:line, problem, fix]
- **Warnings** (should fix)
- **Suggestions** (optional)
