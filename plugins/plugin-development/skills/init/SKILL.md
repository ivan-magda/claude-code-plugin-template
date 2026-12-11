---
description: Scaffold a new Claude Code plugin (skills-first layout, manifest, README) in the current project or marketplace
argument-hint: "<plugin-name>"
disable-model-invocation: true
---

# Initialize a plugin

Scaffold a new plugin named `$0`. Read `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/schemas/plugin-manifest.md` if you need field details.

## 1. Check the name

The plugin name is `$0`. If it is empty, ask for one and stop.

Hard rules (`claude plugin validate` errors), from https://code.claude.com/docs/en/plugins/manifest-reference#name:

- No spaces, `@`, `:`, `/` or `\`, control or bidi characters.
- Not reserved: doesn't start with `claude-`, `anthropic-`, `anthropics-`, or `cc-plugin-`; isn't exactly `claude`, `anthropic`, `anthropics`, `claude-code`, or `claude-mods`; doesn't put `official` next to `claude` or `anthropic`.

Conventions (warnings or advice): kebab-case (`my-plugin`); avoid `claude`/`anthropic` as a whole word anywhere. The name is permanent once published, so confirm it with the user if it looks provisional.

If a hard rule fails, explain why and ask for another name.

## 2. Pick the location

- If the current directory has `.claude-plugin/marketplace.json`, create the plugin at `plugins/$0/` (or under the directory in `metadata.pluginRoot`, if set) and offer to add a marketplace entry in step 5.
- Otherwise create it at `./$0/`.
- If the target directory already exists and isn't empty, stop and say so. A directory without `plugin.json` can still be a working plugin (the manifest is optional), and scaffolding would overwrite its files. Suggest `/plugin-development:add-skill` and the other `add-*` skills for an existing plugin.

For a personal plugin outside any project, mention the official alternative instead: `claude plugin init $0 [--with skills hooks ...]` scaffolds it at `~/.claude/skills/$0/`, where it loads as `$0@skills-dir` (https://code.claude.com/docs/en/plugins/cli-reference#plugin-init).

## 3. Ask what to include

Ask which starter components the user wants. Default: one skill. Create only what they choose; don't create empty component folders.

| Choice | Creates |
| :- | :- |
| skill (default) | `skills/<skill-name>/SKILL.md` from the skill template |
| agent | `agents/<agent-name>.md` from the agent template |
| hooks | `hooks/hooks.json` with `{"hooks": {}}` and an empty `scripts/` |
| mcp | `.mcp.json` with `{"mcpServers": {}}` |

Templates are in `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/templates/`.

## 4. Write the files

`<root>/.claude-plugin/plugin.json`:

```json
{
  "name": "$0",
  "version": "0.1.0",
  "description": "TODO: one sentence on what this plugin does",
  "author": {
    "name": "TODO"
  },
  "license": "MIT",
  "keywords": []
}
```

Fill `author.name` from `git config user.name` if it's set. Only `plugin.json` goes in `.claude-plugin/`; every component folder goes at the plugin root. Don't add `skills`, `commands`, `agents`, or `hooks` keys to the manifest: the default folders are scanned automatically.

`<root>/README.md`:

````markdown
# $0

TODO: what the plugin does and who it's for.

## Install

```
/plugin marketplace add <owner>/<repo>
/plugin install $0@<marketplace-name>
```

## Usage

TODO: list each skill as /$0:<skill-name> with an example.
````

Then the components chosen in step 3. For a starter skill, ask for its name and a one-line description that says what it does and when to use it.

## 5. Register in the marketplace (only if step 2 found one)

Ask before editing. Append to `plugins` in `.claude-plugin/marketplace.json`:

```json
{
  "name": "$0",
  "source": "./plugins/$0",
  "description": "<same as plugin.json description>"
}
```

The entry `name` must match the manifest `name`, and a relative `source` starts with `./` (https://code.claude.com/docs/en/plugins/marketplace-reference#plugin-entries). Don't set `version` in both places.

## 6. Validate and report

Run `claude plugin validate <root>` and show the result. Warnings about the TODO description are expected until the user fills it in.

Report:

```
Created <root>/
  .claude-plugin/plugin.json
  README.md
  <components created>

Next:
  1. Fill in the TODOs in plugin.json and README.md
  2. Add components: /plugin-development:add-skill, add-agent, add-hook
  3. Validate:       /plugin-development:validate <root>
  4. Try it:         claude --plugin-dir <root>   (then /reload-plugins after edits)
```
