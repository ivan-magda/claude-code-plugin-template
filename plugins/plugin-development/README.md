# plugin-development

A toolkit for building Claude Code plugins: a reference skill grounded in the official docs, user-invoked skills that scaffold and validate, a review agent, and a hook that re-validates plugin files after every edit.

## Install

From this repository's root, in a Claude Code session:

```
/plugin marketplace add ./
/plugin install plugin-development@my-team-plugin-marketplace
```

Or from your shell:

```bash
claude plugin marketplace add ./
claude plugin install plugin-development@my-team-plugin-marketplace
```

`my-team-plugin-marketplace` is the `name` in this repo's `.claude-plugin/marketplace.json`; if you renamed it, use your name. A relative path must start with `./` or `../` (otherwise it's read as a GitHub repository). If you host the template on GitHub, users add it with `/plugin marketplace add <owner>/<repo>`. See [Install and manage plugins](https://code.claude.com/docs/en/plugins/install#add-a-marketplace).

To work on this plugin itself without installing it: `claude --plugin-dir ./plugins/plugin-development`, then `/reload-plugins` after edits.

## Quick start

```
/plugin-development:init my-plugin           # scaffold (skills-first)
/plugin-development:add-skill review "Review a PR for style issues. Use when asked to review a PR."
/plugin-development:validate my-plugin       # claude plugin validate + extra checks
/plugin-development:test-local my-plugin     # how to load it with --plugin-dir or a local marketplace
```

## What's inside

### Action skills

The actions live in `skills/<name>/SKILL.md`, the form the docs recommend over `commands/` ([Commands](https://code.claude.com/docs/en/plugins/components#commands)). They run as `/plugin-development:<name>`.

| Skill | Does | Invoked by |
| :- | :- | :- |
| `/plugin-development:init <name>` | Scaffold a plugin: manifest, README, chosen starter components; registers it in the marketplace if run from one | You |
| `/plugin-development:add-skill <name> "<description>"` | Add `skills/<name>/SKILL.md` (the preferred component for actions and knowledge) | You |
| `/plugin-development:add-command <name> "<description>"` | Add a flat `commands/<name>.md` to another plugin (older form; offers a skill instead) | You |
| `/plugin-development:add-agent <name> "<description>"` | Add `agents/<name>.md` with only the fields plugin agents support | You |
| `/plugin-development:add-hook <Event> [matcher]` | Add a hook to `hooks/hooks.json` plus a script | You |
| `/plugin-development:validate [path] [--strict]` | Run `claude plugin validate`, then extra checks it doesn't cover | You or Claude |
| `/plugin-development:test-local [path] [--marketplace]` | Explain and prepare a local test session | You |

Skills that write files set `disable-model-invocation: true`, so Claude doesn't run them on its own; it can suggest them, and it runs one when your message names it ([Control who invokes a skill](https://code.claude.com/docs/en/skills#control-who-invokes-a-skill)). Positional arguments are 0-based inside the skill files (`$0` is the first argument).

### Skill: `plugin-authoring`

Runs as `/plugin-development:plugin-authoring`, and Claude loads it on its own for plugin work (manifests, marketplaces, skills, agents, hooks, validation, release). Its `SKILL.md` is a short workflow plus a map; details live in reference files:

| File | Covers |
| :- | :- |
| `schemas/plugin-manifest.md` | Every `plugin.json` field, name rules, path keys, `userConfig`, `dependencies`, `engines`, path variables |
| `schemas/skill-agent-frontmatter.md` | Skill, command, and plugin-agent frontmatter; arguments; invocation control |
| `schemas/hooks-schema.md` | Every hook event, matchers, handler types, input/output, exit codes, `defer` |
| `schemas/other-components.md` | MCP and LSP servers, output styles, themes, monitors, `bin/`, channels, workflows, mods |
| `schemas/marketplace-schema.md` | `marketplace.json`, plugin sources, strict mode, reserved names |
| `best-practices/distribution.md` | Install scopes, `claude plugin` CLI, caching, versions, updates, team settings |
| `best-practices/organization.md`, `naming-conventions.md`, `common-mistakes.md` | Structure, naming, mistakes and fixes |
| `examples/`, `templates/` | A worked plugin, the test loop, copy-ready files |

Claude Code also ships a built-in skill named `plugin-authoring` for writing mods (JavaScript hooks modules that draw UI). This plugin's skill doesn't set a frontmatter `name`, so the bare `/plugin-authoring` stays with the built-in one ([Ask Claude for a mod](https://code.claude.com/docs/en/plugins/mods/create#ask-claude-for-a-mod)).

### Agent: `plugin-reviewer`

A read-only reviewer (`Read`, `Grep`, `Glob`) that checks a plugin or marketplace against the reference files and returns a severity-ranked report with doc links. Ask for it by name ("use the plugin-reviewer agent on ./my-plugin"), mention `@agent-plugin-development:plugin-reviewer`, or run a session as it with `claude --agent plugin-development:plugin-reviewer` ([Invoke subagents explicitly](https://code.claude.com/docs/en/sub-agents#invoke-subagents-explicitly)).

### Hooks

| Event | Matcher | Script | Behavior |
| :- | :- | :- | :- |
| `PostToolUse` | `Write\|Edit` | `scripts/validate-plugin.sh` | When the edited file is a manifest, marketplace file, `hooks.json`, `.mcp.json`, `.lsp.json`, `SKILL.md`, agent, or command, runs `claude plugin validate` on the enclosing plugin or marketplace. On failure it exits `2`, which shows the errors to Claude; it never blocks the edit. Skips quietly if `jq` or `claude` is missing (falls back to a JSON syntax check when only `claude` is missing) |
| `PostToolUse` | `Write\|Edit` | `scripts/format-or-lint.sh` | A no-op stub to extend with your formatter |

Hook behavior: [Hooks reference](https://code.claude.com/docs/en/hooks#exit-code-output).

## Development workflow

1. `/plugin-development:init my-plugin`
2. Add skills (and agents or hooks if needed) with the `add-*` skills, then fill them in.
3. `/plugin-development:validate my-plugin` (or `claude plugin validate my-plugin --strict` in CI).
4. `claude --plugin-dir ./my-plugin`; run `/reload-plugins` after each edit; check `/plugin` for errors.
5. Before release: test the install path through a local marketplace (`/plugin-development:test-local my-plugin --marketplace`), ask the `plugin-reviewer` agent for a review, and optionally measure behavior with `claude plugin eval`.
6. Distribute through a marketplace: see `best-practices/distribution.md`.

Full loop: [Test and debug](https://code.claude.com/docs/en/plugins/create#test-and-debug).

## Troubleshooting

- **Plugin not loading:** `claude plugin validate <path>`, then the **Errors** tab in `/plugin` ([Troubleshoot plugins](https://code.claude.com/docs/en/plugins/troubleshooting)).
- **Edits not showing:** run `/reload-plugins`. Plugins installed from git or URL sources are cached copies and need a `version` change to update ([In-place and copied plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins)).
- **Hook not running:** check the event name's case, that the script is executable, and the debug log from `claude --debug` ([Debug hooks](https://code.claude.com/docs/en/hooks#debug-hooks)).
- **The validate hook reports errors you didn't cause:** it validates the whole enclosing plugin, so it surfaces existing problems too. Run `/plugin-development:validate` for the full report.

## Keeping this plugin current

Every rule in the skill links to the page of https://code.claude.com/docs/en/ it comes from. The repository mirrors those pages in `docs/`. A weekly workflow refreshes the mirror and opens a pull request when the docs change; its title ends with "(skill needs update)" when the skill no longer covers every hook event and field the docs list, or a doc link broke (see `docs/README.md`). When updating the skill, follow `skills/plugin-authoring/testing-plugin-authoring.md`.

Maintainer note: every `SKILL.md` and the agent file are substituted by Claude Code when they load, so they contain the plugin-root or skill-dir placeholders in `${...}` form only where the substituted path is intended (paths to this plugin's own reference files). Where they teach plugin authors to write a placeholder, they name it bare. Exact snippets live in the reference files, which Claude reads with the Read tool and which keep the placeholders intact ([Where each variable resolves](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)).

## License

MIT
