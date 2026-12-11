# Naming conventions

How to name plugins, marketplaces, and components. This file gives conventions and their reasons. The hard rules the validator enforces live in the schema files and are only summarized here:

- Plugin `name` rules and reserved names: [../schemas/plugin-manifest.md](../schemas/plugin-manifest.md#name-rules)
- Marketplace and entry name rules: [../schemas/marketplace-schema.md](../schemas/marketplace-schema.md#name-rules-and-reserved-names)
- Skill, command, and agent name rules and namespacing: [../schemas/skill-agent-frontmatter.md](../schemas/skill-agent-frontmatter.md#naming-and-namespacing)

## Plugin names

Use **kebab-case** that says what the plugin does: `code-review-tools`, `deploy-helpers`, `python-lint`.

| Rule or convention | Source |
| :- | :- |
| No spaces, `@`, `:`, path separators, control or bidi characters (error) | [manifest-reference#name](https://code.claude.com/docs/en/plugins/manifest-reference#name) |
| Not kebab-case: validate warning | same |
| Reserved: prefixes `claude-`, `anthropic-`, `anthropics-`, `cc-plugin-`; exact `claude`, `anthropic`, `anthropics`, `claude-code`, `claude-mods`; `official` next to `claude`/`anthropic` (error). `claude`/`anthropic` as a whole word elsewhere (warning) | same |
| Treat the name as permanent. Users install, enable, and configure by `name@marketplace`, so a rename is effectively a new plugin. Marketplaces can map an old name with `renames` | [publish#prepare-your-plugin-for-release](https://code.claude.com/docs/en/plugins/publish#prepare-your-plugin-for-release), [marketplace-reference#top-level-fields](https://code.claude.com/docs/en/plugins/marketplace-reference#top-level-fields) |
| Need a friendlier label with spaces or capitals? Set `displayName`. It's display-only and never used for namespacing | [manifest-reference#fields](https://code.claude.com/docs/en/plugins/manifest-reference#fields) |
| Keep the marketplace entry `name` identical to the manifest `name`. The entry name is the install and `enabledPlugins` key; the manifest name is the component prefix | [create-marketplace#keep-the-entry-name-and-the-manifest-name-the-same](https://code.claude.com/docs/en/plugins/create-marketplace#keep-the-entry-name-and-the-manifest-name-the-same) |

House style (not a docs rule): avoid redundant words such as `-plugin` or `claude-code-` in the name. The name is always shown in plugin context already.

## Marketplace names

Letters, digits, `.`, `_`, `-`; start with a letter or digit; no `..`. Anything else fails validation, because plugins can't be installed from it. Several official names and look-alikes are reserved. Pick something tied to your team or project, such as `acme-tools`. [marketplace-reference#top-level-fields](https://code.claude.com/docs/en/plugins/marketplace-reference#top-level-fields), [marketplace-reference#reserved-names](https://code.claude.com/docs/en/plugins/marketplace-reference#reserved-names)

## Skills and commands

Every skill and command is namespaced by the plugin name: `skills/review/SKILL.md` in `my-plugin` runs as `/my-plugin:review`. You never need a plugin prefix inside the skill name itself. [components#skills](https://code.claude.com/docs/en/plugins/components#skills)

- **Name the directory, not the frontmatter.** The `skills/<dir>/` name becomes the command. Set frontmatter `name` only when you want a different last segment; that also claims the bare `/name` if nothing else uses it. [skills#how-a-skill-gets-its-command-name](https://code.claude.com/docs/en/skills#how-a-skill-gets-its-command-name)
- **Use kebab-case verbs or verb-noun pairs** for actions users type: `review-pr`, `deploy`, `add-hook`. Use nouns for background-knowledge skills: `api-conventions`, `legacy-system-context`. The docs set no length or case rule for skill names; kebab-case is the convention used throughout the docs' examples.
- **Avoid refused characters**: control and zero-width characters, private-use characters, bidi characters, `<`, `>`, and any blank other than one space between words. In a plugin folder name they become hyphens. [skills#characters-a-skill-name-cant-hold](https://code.claude.com/docs/en/skills#characters-a-skill-name-cant-hold)
- **Group commands with subfolders** only when it helps: `commands/db/migrate.md` runs as `/my-plugin:db:migrate`. [components#commands](https://code.claude.com/docs/en/plugins/components#commands)
- **Write descriptions for matching, not for display.** Claude picks a skill from its `description` (and `when_to_use`), so lead with the main use case and use the words users say. [skills#frontmatter-reference](https://code.claude.com/docs/en/skills#frontmatter-reference)

## Agents

- File: `agents/<name>.md`. Frontmatter `name` is required; the file name doesn't have to match it, but keeping them equal avoids confusion. [sub-agents#frontmatter-reference](https://code.claude.com/docs/en/sub-agents#frontmatter-reference)
- `name`: at most 256 characters, no `:`, can't start with `-`. Use kebab-case role nouns: `code-reviewer`, `security-auditor`, `test-runner`.
- In a plugin the agent is `my-plugin:<name>`; subfolders add segments (`agents/review/security.md` -> `my-plugin:review:security`). [components#organize-agents-in-subfolders](https://code.claude.com/docs/en/plugins/components#organize-agents-in-subfolders)
- Plugin agents have the lowest priority. A user or project agent with the same bare name wins, so pick distinctive names. [sub-agents#choose-the-subagent-scope](https://code.claude.com/docs/en/sub-agents#choose-the-subagent-scope)

## MCP servers, output styles, other components

| Component | You name | Users see | Source |
| :- | :- | :- | :- |
| MCP server | key in `.mcp.json` (`db`) | `plugin:my-plugin:db`; tools `mcp__plugin_my-plugin_db__<tool>` | [../schemas/other-components.md](../schemas/other-components.md) |
| Output style | `output-styles/<name>.md` | `my-plugin:<name>` in `/output-style` | [components#themes-and-output-styles](https://code.claude.com/docs/en/plugins/components#themes-and-output-styles) |
| Workflow | `meta.name` in `workflows/*.js` | `/my-plugin:<name>` | [workflows#distribute-a-workflow-in-a-plugin](https://code.claude.com/docs/en/workflows#distribute-a-workflow-in-a-plugin) |

Hook matchers and permission rules for plugin MCP tools must use the full `mcp__plugin_<plugin>_<server>__<tool>` name. Keep server keys short and kebab-case.

## Scripts and files

- `scripts/` is a convention, not a directory Claude Code looks for. Any path works when hooks reference it through `"${CLAUDE_PLUGIN_ROOT}/..."`. [components#hooks](https://code.claude.com/docs/en/plugins/components#hooks)
- `bin/` is different: its executables are added to the Bash tool's `PATH` while the plugin is enabled, so name them like CLI tools and avoid clashing with common commands. See [../schemas/other-components.md](../schemas/other-components.md).
- Name hook scripts after what they do, not the event: `format-on-save.sh`, `block-secrets.sh`, `validate-manifest.sh`.
- Exact file names Claude Code looks for: `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `SKILL.md`, `hooks/hooks.json`, `.mcp.json`, `.lsp.json`, `monitors/monitors.json`. Case matters. [manifest-reference#standard-layout](https://code.claude.com/docs/en/plugins/manifest-reference#standard-layout)

## Manifest metadata

- `version`: any string; semver (`1.2.0`) is the common choice, and Claude Code doesn't check it. [manifest-reference#version](https://code.claude.com/docs/en/plugins/manifest-reference#version)
- `license`: an SPDX identifier such as `MIT` or `Apache-2.0`. [manifest-reference#fields](https://code.claude.com/docs/en/plugins/manifest-reference#fields)
- `keywords` (manifest) and `category`/`tags` (marketplace entry) are free-form. Use lowercase, consistent terms so search works. [marketplace-reference#plugin-entries](https://code.claude.com/docs/en/plugins/marketplace-reference#plugin-entries)

## Checklist

```
[ ] Plugin name: kebab-case, descriptive, no reserved prefix or exact reserved name
[ ] Marketplace entry name == plugin.json name
[ ] Skill directories: kebab-case; frontmatter name only when overriding
[ ] Agent name: kebab-case role, no ":", distinctive enough not to be shadowed
[ ] Hook scripts named for what they do, referenced via "${CLAUDE_PLUGIN_ROOT}/..."
[ ] claude plugin validate shows no name errors or warnings
```

## Sources

- https://code.claude.com/docs/en/plugins/manifest-reference
- https://code.claude.com/docs/en/plugins/marketplace-reference
- https://code.claude.com/docs/en/plugins/components
- https://code.claude.com/docs/en/plugins/create-marketplace
- https://code.claude.com/docs/en/plugins/publish
- https://code.claude.com/docs/en/skills
- https://code.claude.com/docs/en/sub-agents
- https://code.claude.com/docs/en/workflows
