---
description: >-
  Reference and workflow for building Claude Code plugins and marketplaces. Covers
  .claude-plugin/plugin.json, marketplace.json, skills, commands, agents, hooks/hooks.json,
  MCP and LSP servers, validation with claude plugin validate, and local testing with
  --plugin-dir and /reload-plugins. Use when creating, reviewing, validating, debugging,
  or releasing a plugin or marketplace. For writing a mod (a JavaScript hooks module that
  draws UI), use the built-in /plugin-authoring skill instead.
when_to_use: >-
  The user asks to scaffold a plugin, add a skill, command, agent, or hook to a plugin,
  fix a plugin that doesn't load, write or check plugin.json or marketplace.json, or
  prepare a plugin release.
allowed-tools: Bash(claude plugin validate *)
---

# Plugin authoring

Guide for Claude Code plugin development: layout, manifests, components, validation, local testing, and release. Detail lives in the reference files linked below; read only the one the task needs.

Variable spelling: Claude Code substitutes `${...}` placeholders such as the plugin-root variable inside skill and command bodies, so this file names them bare (`CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, `CLAUDE_SKILL_DIR`). In files you write, always use the `${...}` form, for example a dollar sign and braces around `CLAUDE_PLUGIN_ROOT`. Copy exact snippets from [schemas/hooks-schema.md](schemas/hooks-schema.md) and [schemas/plugin-manifest.md](schemas/plugin-manifest.md), which are read as files and keep the placeholders intact ([Where each variable resolves](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)).

Scope: this skill covers plugins in general. A mod (a plugin with a JavaScript hooks module that draws panes or bands) is written with the built-in `/plugin-authoring` skill (v2.1.287+); this one runs as `/plugin-development:plugin-authoring`. See [Ask Claude for a mod](https://code.claude.com/docs/en/plugins/mods/create#ask-claude-for-a-mod).

## How to work

1. **Diagnose.** Read the layout. Run `claude plugin validate <plugin-dir>` first: it's the authoritative check for the manifest and for skill, agent, and command frontmatter ([Validate the manifest](https://code.claude.com/docs/en/plugins/manifest-reference#validate-the-manifest)).
2. **Propose.** Suggest the smallest change: a `/plugin-development:*` command or a diff. Ask before writing files.
3. **Execute.** Once the user agrees, make the change, or suggest the matching playbook skill below. The `/plugin-development:*` skills that write files are user-triggered (`disable-model-invocation: true`), so the user runs them, or names them in their message ([Where you write the skill's name](https://code.claude.com/docs/en/skills#where-you-write-the-skills-name)).
4. **Verify.** Validate again, then load the plugin with `--plugin-dir` and run `/reload-plugins` after each edit ([Test and debug](https://code.claude.com/docs/en/plugins/create#test-and-debug)).
5. **Escalate.** For a full audit, delegate to the `plugin-development:plugin-reviewer` agent. Ask for it by name, or mention `@agent-plugin-development:plugin-reviewer` ([Invoke subagents explicitly](https://code.claude.com/docs/en/sub-agents#invoke-subagents-explicitly)). `/agents` no longer opens a management UI ([Commands](https://code.claude.com/docs/en/commands#all-commands)).

## Plugin at a glance

```text
my-plugin/
├── .claude-plugin/
│   └── plugin.json        # manifest (optional; only this file goes in .claude-plugin/)
├── skills/<name>/SKILL.md # preferred for actions and knowledge -> /my-plugin:<name>
├── agents/<name>.md       # subagents -> my-plugin:<name>
├── hooks/hooks.json       # {"hooks": {...}}, same shape as settings.json hooks
├── .mcp.json              # MCP servers
└── scripts/               # files your hooks call
```

- The manifest is optional. Without it, components load from the standard layout and the name comes from the marketplace entry or the directory. If present, `name` is its only required field ([Manifest file](https://code.claude.com/docs/en/plugins/manifest-reference#manifest-file), [Fields](https://code.claude.com/docs/en/plugins/manifest-reference#fields)).
- Every component is namespaced by the plugin name: `skills/review/` in `my-plugin` runs as `/my-plugin:review` ([Skills](https://code.claude.com/docs/en/plugins/components#skills)).
- Components saved inside `.claude-plugin/` don't load ([Plugin layout](https://code.claude.com/docs/en/plugins/create#plugin-layout)).
- `commands/` holds flat Markdown files, the older form of skills. It still works. Use `skills/` for new work ([Commands](https://code.claude.com/docs/en/plugins/components#commands)).
- The full layout also has `.lsp.json`, `output-styles/`, `themes/`, `monitors/monitors.json`, `workflows/`, and `bin/` ([Standard layout](https://code.claude.com/docs/en/plugins/manifest-reference#standard-layout)).

| Building | Read |
| :- | :- |
| `plugin.json` fields, name rules, path keys, `userConfig`, `dependencies`, `engines`, path variables | [schemas/plugin-manifest.md](schemas/plugin-manifest.md) |
| `SKILL.md`, command, and plugin agent frontmatter; arguments; invocation control | [schemas/skill-agent-frontmatter.md](schemas/skill-agent-frontmatter.md) |
| `hooks/hooks.json`: events, matchers, handler types, input/output, exit codes | [schemas/hooks-schema.md](schemas/hooks-schema.md) |
| MCP and LSP servers, output styles, themes, monitors, `bin/`, channels, workflows, mods | [schemas/other-components.md](schemas/other-components.md) |
| `marketplace.json`, plugin sources, strict mode | [schemas/marketplace-schema.md](schemas/marketplace-schema.md) |
| Install scopes, `claude plugin` CLI, caching, versions, updates, team settings | [best-practices/distribution.md](best-practices/distribution.md) |
| Which component to use and how to structure a plugin | [best-practices/organization.md](best-practices/organization.md) |
| Names for plugins, skills, agents, scripts, marketplaces | [best-practices/naming-conventions.md](best-practices/naming-conventions.md) |
| Mistakes and their fixes | [best-practices/common-mistakes.md](best-practices/common-mistakes.md) |
| Worked example and the local test loop | [examples/simple-plugin.md](examples/simple-plugin.md), [examples/testing-workflow.md](examples/testing-workflow.md) |
| Copy-ready files | [templates/](templates/) |
| Testing this skill | [testing-plugin-authoring.md](testing-plugin-authoring.md) |

## Playbooks

This plugin's user-invoked skills (in `skills/` next to this one):

| Goal | Command |
| :- | :- |
| Scaffold a plugin in the current repo | `/plugin-development:init <plugin-name>` |
| Add a skill (user-invocable action or knowledge) | `/plugin-development:add-skill <name> "<description>"` |
| Add a flat command file (older form) | `/plugin-development:add-command <name> "<description>"` |
| Add a subagent | `/plugin-development:add-agent <name> "<description>"` |
| Add a hook | `/plugin-development:add-hook <event> <matcher>` |
| Validate | `/plugin-development:validate`: runs `claude plugin validate`, then extra checks |
| Test locally | `/plugin-development:test-local` |

Official CLI equivalents ([Plugin commands reference](https://code.claude.com/docs/en/plugins/cli-reference#claude-plugin-commands)):

| Goal | Command |
| :- | :- |
| Scaffold a personal plugin under `~/.claude/skills/<name>/` that loads as `<name>@skills-dir` | `claude plugin init <name> [--with skills hooks ...]` ([plugin init](https://code.claude.com/docs/en/plugins/cli-reference#plugin-init)) |
| Validate a plugin or marketplace directory | `claude plugin validate <path> [--strict] [--json]`, or `/plugin validate <path>` in a session. `--json` needs v2.1.259+ ([plugin validate](https://code.claude.com/docs/en/plugins/cli-reference#plugin-validate)) |
| Load for one session | `claude --plugin-dir ./my-plugin` (repeatable; a folder of plugins needs v2.1.265+) ([Flags](https://code.claude.com/docs/en/plugins/cli-reference#flags-that-load-a-plugin-for-one-session)) |
| Apply on-disk edits in a running session | `/reload-plugins` ([/reload-plugins](https://code.claude.com/docs/en/plugins/cli-reference#reload-plugins)) |
| Check that the plugin changes Claude's behavior | `claude plugin eval` (v2.1.269+) ([plugin eval](https://code.claude.com/docs/en/plugins/cli-reference#plugin-eval)) |
| Tag a release `<name>--v<version>` | `claude plugin tag [path] [--dry-run]` ([plugin tag](https://code.claude.com/docs/en/plugins/cli-reference#plugin-tag)) |

### Create a plugin

1. `/plugin-development:init <plugin-name>`, or hand-create the layout above.
2. Fill in `plugin.json`: `name` (kebab-case, permanent), `description`, `author` ([Prepare your plugin for release](https://code.claude.com/docs/en/plugins/publish#prepare-your-plugin-for-release)).
3. Add components, skills first: `/plugin-development:add-skill`.
4. `claude plugin validate ./my-plugin`.
5. `claude --plugin-dir ./my-plugin`, then run `/my-plugin:<skill>`.

### Add a skill

1. `/plugin-development:add-skill <name> "<what it does and when to use it>"`.
2. Write `description` with the key use case first. Combined `description` and `when_to_use` text is cut at 1,536 characters in the skill listing ([Frontmatter reference](https://code.claude.com/docs/en/skills#frontmatter-reference)).
3. For a side-effecting action the user should trigger, set `disable-model-invocation: true`. Claude then can't run it on its own, and its description stays out of context ([Control who invokes a skill](https://code.claude.com/docs/en/skills#control-who-invokes-a-skill)).
4. Keep `SKILL.md` under 500 lines; move detail into sibling files linked from it ([Add supporting files](https://code.claude.com/docs/en/skills#add-supporting-files)).
5. Reference bundled files through `CLAUDE_SKILL_DIR` or `CLAUDE_PLUGIN_ROOT` in `${...}` form in the skill body. These are substituted inline and are not set in the Bash tool's environment ([Available string substitutions](https://code.claude.com/docs/en/skills#available-string-substitutions), [Where each variable resolves](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)).

All fields and their rules: [schemas/skill-agent-frontmatter.md](schemas/skill-agent-frontmatter.md).

## Dev loop

Run these in order when a change doesn't show up ([Test and debug](https://code.claude.com/docs/en/plugins/create#test-and-debug)):

1. `claude plugin validate <path>` in the shell. Exit `0` means it passed; `--strict` also fails on warnings.
2. `/reload-plugins` in the session. It prints `Reloaded: N plugins · N skills · ...`, plus an error count when something failed.
3. `/plugin`: the **Installed** tab lists the components found; the **Errors** tab lists load failures and why.
4. `claude --plugin-dir ./my-plugin plugin list` in the shell shows the session-only plugin and its status.
5. For hooks: `claude --debug` (log at `~/.claude/debug/<session-id>.txt`), trigger the event, read the log ([Debug hooks](https://code.claude.com/docs/en/hooks#debug-hooks)).

Point `--plugin-dir` at the plugin root, not at a marketplace root. A marketplace root loads none of the plugins under it, with no error. Full loop, including local marketplace installs: [examples/testing-workflow.md](examples/testing-workflow.md).

## Checklists

### Structure and components

```
[ ] Only plugin.json is inside .claude-plugin/; component dirs sit at the plugin root
[ ] plugin.json (if present) has a kebab-case name with no reserved prefix
    (claude-, anthropic-, anthropics-, cc-plugin-)
[ ] New actions and knowledge are skills/<name>/SKILL.md, not commands/
[ ] Every skill has a description that says what it does and when to use it
[ ] Side-effecting skills set disable-model-invocation: true
[ ] Plugin agents don't rely on permissionMode, hooks, mcpServers, or initialPrompt
    (ignored for plugin agents); hooks go in hooks/hooks.json, servers in .mcp.json
[ ] hooks/hooks.json has a top-level "hooks" key; event names match case exactly
[ ] Hook commands reference scripts through CLAUDE_PLUGIN_ROOT in ${...} form, inside
    escaped double quotes, or use exec form (args); see schemas/hooks-schema.md
[ ] Hook scripts are executable (chmod +x)
[ ] Persistent state goes in CLAUDE_PLUGIN_DATA, not CLAUDE_PLUGIN_ROOT
[ ] Manifest component paths start with ./ and stay inside the plugin root (no ..)
[ ] Instructions that must load as context are a skill, not a root CLAUDE.md
[ ] claude plugin validate passes
```

Sources: [name](https://code.claude.com/docs/en/plugins/manifest-reference#name), [Frontmatter fields in plugin agents](https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents), [Environment, quoting, and matching MCP tools](https://code.claude.com/docs/en/plugins/components#environment-quoting-and-matching-mcp-tools), [Hooks](https://code.claude.com/docs/en/plugins/components#hooks), [Environment variables](https://code.claude.com/docs/en/plugins/manifest-reference#environment-variables), [Path rules](https://code.claude.com/docs/en/plugins/manifest-reference#path-rules), [Standard layout](https://code.claude.com/docs/en/plugins/manifest-reference#standard-layout).

### Release

```
[ ] name is final: users install and configure by name@marketplace, so a rename is a new plugin
[ ] Versioning decided: bump "version" every release, or omit it in a git-hosted
    marketplace so the commit SHA is the version
[ ] claude plugin validate --strict passes (drop --strict if you omit version on purpose)
[ ] Installs from a local marketplace: claude plugin marketplace add ./path, then install
[ ] description, author, homepage, repository set; README.md at the plugin root with an install line
[ ] Marketplace entry name matches the manifest name
[ ] No files referenced outside the plugin directory (installed copies don't include them)
[ ] engines.claude-code set if the plugin needs a minimum version (field needs v2.1.323+)
[ ] Eval suite passes, if you have one: claude plugin eval
```

Sources: [Prepare your plugin for release](https://code.claude.com/docs/en/plugins/publish#prepare-your-plugin-for-release), [How Claude Code computes the version](https://code.claude.com/docs/en/plugins/loading#how-claude-code-computes-the-version), [Advice on the README](https://code.claude.com/docs/en/plugins/cli-reference#advice-on-the-readme), [Keep the entry name and the manifest name the same](https://code.claude.com/docs/en/plugins/create-marketplace#keep-the-entry-name-and-the-manifest-name-the-same), [In-place and copied plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins), [Fields](https://code.claude.com/docs/en/plugins/manifest-reference#fields).

## Red flags

| About to | Instead | Why |
| :- | :- | :- |
| Put `skills/`, `agents/`, or `hooks/` inside `.claude-plugin/` | Put them at the plugin root | Components there don't load ([Plugin layout](https://code.claude.com/docs/en/plugins/create#plugin-layout)) |
| Set `"commands"`, `"agents"`, `"outputStyles"`, or `"workflows"` in `plugin.json` while keeping the default folder | List the default folder too, e.g. `["./commands/", "./extras/"]`, or omit the key | These keys replace the default scan; `skills` adds to it; `hooks`, `mcpServers`, `lspServers` merge ([How each key combines](https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location)) |
| Point `"agents"` at a directory | List agent `.md` files | Directories aren't accepted ([Fields](https://code.claude.com/docs/en/plugins/manifest-reference#fields)) |
| Leave the plugin-root variable unquoted in a shell-form hook `command` | Wrap the whole path in escaped double quotes, or use exec form with `args` (exact snippet: [schemas/hooks-schema.md](schemas/hooks-schema.md)) | A path with spaces splits; the validator warns ([Quoting and path separators](https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators)) |
| Use a relative script path such as `./scripts/x.sh` in a hook | Build the path from `CLAUDE_PLUGIN_ROOT` in `${...}` form | The placeholder finds the plugin root whatever directory the hook runs in ([Reference scripts by path](https://code.claude.com/docs/en/hooks#reference-scripts-by-path)) |
| Reference `../shared` from the plugin | Move the files inside the plugin | Paths escaping the root are rejected, and installed copies don't include them ([Paths that escape the plugin directory](https://code.claude.com/docs/en/plugins/loading#paths-that-escape-the-plugin-directory)) |
| Ship a root `CLAUDE.md` for instructions | Write a skill | It isn't loaded; validate warns ([Skills](https://code.claude.com/docs/en/plugins/components#skills)) |
| Set `permissionMode`, `hooks`, or `mcpServers` in a plugin agent | Use plugin hooks and `.mcp.json` | Ignored for plugin agents ([Frontmatter fields in plugin agents](https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents)) |
| Name the plugin `claude-*`, `anthropic-*`, or `cc-plugin-*` | Name it for what it does | Validation error: reserved ([name](https://code.claude.com/docs/en/plugins/manifest-reference#name)) |
| Keep `"version"` unchanged while pushing fixes | Bump it, or omit it | Users stay on the cached copy until the string changes ([How Claude Code computes the version](https://code.claude.com/docs/en/plugins/loading#how-claude-code-computes-the-version)) |
| Rely on a skill to enforce a rule every time | Add a hook | A hook runs on its event whether or not Claude follows the skill ([Claude stops following a skill](https://code.claude.com/docs/en/skills#claude-stops-following-a-skill)) |
| Make every skill model-invocable | Set `disable-model-invocation: true` on user-only actions | Each model-invocable skill's name and description sit in context every turn ([What an enabled plugin adds](https://code.claude.com/docs/en/plugins/overview#what-an-enabled-plugin-adds-to-your-sessions)) |

Most load failures are reported, not silent: check the `/plugin` **Errors** tab, `claude plugin list`, and the `/reload-plugins` summary. More cases: [best-practices/common-mistakes.md](best-practices/common-mistakes.md).

## Troubleshooting map

| Symptom | First check | Docs |
| :- | :- | :- |
| Plugin loads, skills missing | `skills/` at the root, not in `.claude-plugin/`; `skills` entries are directories, not `SKILL.md` files | [Plugin loads but its skills are missing](https://code.claude.com/docs/en/plugins/troubleshooting#plugin-loads-but-its-skills-are-missing) |
| `/my-plugin:skill` works, Claude never uses it | `disable-model-invocation`, description keywords, truncated listing; measure with `claude plugin eval` | [Skill loads but Claude never invokes the skill](https://code.claude.com/docs/en/plugins/troubleshooting#skill-loads-but-claude-never-invokes-the-skill) |
| `<component> path not found` | Manifest path wrong or directory missing | [`commands path not found`](https://code.claude.com/docs/en/plugins/troubleshooting#commands-path-not-found) |
| Hooks don't load | Valid JSON with a top-level `hooks` key; `claude plugin validate` | [Hooks fail to load](https://code.claude.com/docs/en/plugins/troubleshooting#hooks-fail-to-load) |
| `<hook> hook failed` in transcript | Read stderr; unquoted plugin-root path; missing interpreter; not executable | [`hook failed` notices](https://code.claude.com/docs/en/plugins/troubleshooting#hook-failed-notices-in-the-transcript) |
| Hook loads but never fires | Event name case, matcher, debug log; another plugin with the same name | [Hook loads but never fires](https://code.claude.com/docs/en/plugins/troubleshooting#hook-loads-but-never-fires) |
| Works with `--plugin-dir`, breaks after install | Files outside the plugin directory | [Files the plugin references outside its directory](https://code.claude.com/docs/en/plugins/troubleshooting#files-the-plugin-references-outside-its-directory-arent-found) |
| `claude plugin validate` errors | Look up each message | [`claude plugin validate` reports errors](https://code.claude.com/docs/en/plugins/troubleshooting#claude-plugin-validate-reports-errors) |

## Sources

- https://code.claude.com/docs/en/plugins/overview
- https://code.claude.com/docs/en/plugins/create
- https://code.claude.com/docs/en/plugins/components
- https://code.claude.com/docs/en/plugins/manifest-reference
- https://code.claude.com/docs/en/plugins/cli-reference
- https://code.claude.com/docs/en/plugins/loading
- https://code.claude.com/docs/en/plugins/publish
- https://code.claude.com/docs/en/plugins/troubleshooting
- https://code.claude.com/docs/en/plugins/create-marketplace
- https://code.claude.com/docs/en/plugins/mods/create
- https://code.claude.com/docs/en/skills
- https://code.claude.com/docs/en/sub-agents
- https://code.claude.com/docs/en/hooks
- https://code.claude.com/docs/en/commands
