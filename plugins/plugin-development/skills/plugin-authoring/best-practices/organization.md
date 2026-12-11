# Organizing a plugin

How to decide what goes in a plugin and how to lay it out. Exact paths, manifest keys, and how custom paths combine with defaults are in [../schemas/plugin-manifest.md](../schemas/plugin-manifest.md#standard-layout). Naming is in [naming-conventions.md](naming-conventions.md).

## Do you need a plugin at all?

Skills, subagents, hooks, and MCP servers all work without a plugin: a skill in `~/.claude/skills/` or `.claude/skills/` is enough for one person or one repo. Package a plugin when you want several of them shipped as one unit, installed in many projects, versioned, or shared through a marketplace. [overview#decide-whether-you-need-a-plugin](https://code.claude.com/docs/en/plugins/overview#decide-whether-you-need-a-plugin)

An existing `.claude/` setup can be converted: [create#convert-an-existing-claude-setup](https://code.claude.com/docs/en/plugins/create#convert-an-existing-claude-setup).

## Pick the component for the job

| You want | Use | Why |
| :- | :- | :- |
| An action the user triggers (`/my-plugin:deploy`) | Skill with `disable-model-invocation: true` | Skills are the current form of commands; the flag keeps Claude from running side effects on its own |
| Knowledge or a procedure Claude applies when relevant | Skill (model-invocable) | Claude loads it from its `description` |
| Background knowledge users never type | Skill with `user-invocable: false` | Hidden from the `/` menu, still loaded by Claude |
| A focused worker with its own context and tool limits | Agent (`agents/*.md`) | Runs in a separate context; returns a summary |
| A rule that must hold every time | Hook | Runs on its event whether or not Claude follows instructions ([components#skills](https://code.claude.com/docs/en/plugins/components#skills)) |
| A judgment call at a lifecycle point | `prompt` or `agent` hook | Model-evaluated condition ([hooks-guide#prompt-based-hooks](https://code.claude.com/docs/en/hooks-guide#prompt-based-hooks)) |
| Tools from an external system | MCP server (`.mcp.json`) | Claude gets new tools |
| Code intelligence for a language | LSP server (`.lsp.json`) | [code-intelligence](https://code.claude.com/docs/en/plugins/code-intelligence) |
| Something that watches a log or status in the background | Monitor (`monitors/monitors.json`) | Output reaches Claude as notifications ([components#monitors](https://code.claude.com/docs/en/plugins/components#monitors)) |
| A CLI tool Claude runs by name | `bin/` | On the Bash tool's `PATH` while enabled ([components#executables](https://code.claude.com/docs/en/plugins/components#executables)) |
| Orchestration of many subagents | Workflow (`workflows/*.js`) | [workflows#distribute-a-workflow-in-a-plugin](https://code.claude.com/docs/en/workflows#distribute-a-workflow-in-a-plugin) |
| Panes, bands, or JavaScript event handlers inside Claude Code | Mod (hooks module) | [mods/overview](https://code.claude.com/docs/en/plugins/mods/overview); use the built-in `/plugin-authoring` skill to write one |

Details for MCP, LSP, monitors, `bin/`, output styles, themes, channels, workflows, and mods: [../schemas/other-components.md](../schemas/other-components.md).

## Layout patterns

Keep everything at the plugin root except `plugin.json`, which is the only file in `.claude-plugin/`. [create#plugin-layout](https://code.claude.com/docs/en/plugins/create#plugin-layout)

**Skill-only plugin** (the common case):

```text
my-plugin/
├── .claude-plugin/plugin.json
└── skills/
    └── review/
        ├── SKILL.md
        └── checklist.md        # loaded only when SKILL.md points Claude to it
```

**Skills plus automation:**

```text
my-plugin/
├── .claude-plugin/plugin.json
├── skills/<name>/SKILL.md
├── agents/<name>.md
├── hooks/hooks.json            # {"hooks": {...}}
├── scripts/                    # convention only; hooks reference "${CLAUDE_PLUGIN_ROOT}/scripts/..."
└── .mcp.json
```

**Single-skill plugin:** a `SKILL.md` at the plugin root, with no `skills/` folder and no `skills` key, loads as one skill. Set its `name`, or a marketplace install names it after the cache directory. [components#skills](https://code.claude.com/docs/en/plugins/components#skills)

**Marketplace repo with several plugins** (this repository's shape):

```text
repo/
├── .claude-plugin/marketplace.json
└── plugins/
    ├── plugin-a/   (.claude-plugin/plugin.json, skills/, ...)
    └── plugin-b/
```

Entries use relative sources such as `"./plugins/plugin-a"`. See [../schemas/marketplace-schema.md](../schemas/marketplace-schema.md).

## Rules that shape the layout

- **Stay inside the plugin directory.** Installed plugins are copied to a cache, so `../shared` and symlinks that leave the plugin aren't available after install. [loading#paths-that-escape-the-plugin-directory](https://code.claude.com/docs/en/plugins/loading#paths-that-escape-the-plugin-directory)
- **Reference bundled files through variables.** `${CLAUDE_PLUGIN_ROOT}` (changes on every update; read-only use) and `${CLAUDE_PLUGIN_DATA}` (survives updates; for `node_modules`, venvs, caches). [manifest-reference#environment-variables](https://code.claude.com/docs/en/plugins/manifest-reference#environment-variables)
- **Prefer default folders.** Only set a manifest path key when a component lives elsewhere, and check whether that key replaces or adds to the default scan. [manifest-reference#how-each-key-combines-with-its-default-location](https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location)
- **No root `CLAUDE.md` for instructions.** It isn't loaded from a plugin; write a skill. [components#skills](https://code.claude.com/docs/en/plugins/components#skills)
- **Node dependencies:** a marketplace install runs a registry-only install for `package.json` plus a supported lockfile. Don't rely on install scripts. [loading#nodejs-package-dependencies](https://code.claude.com/docs/en/plugins/loading#nodejs-package-dependencies)

## Keep the context cost low

An enabled plugin is part of every session. Each skill, agent, and command that Claude can invoke on its own puts its name and description in context on every turn; the full text loads only when used. [overview#what-an-enabled-plugin-adds-to-your-sessions](https://code.claude.com/docs/en/plugins/overview#what-an-enabled-plugin-adds-to-your-sessions)

- Set `disable-model-invocation: true` on user-only actions; their descriptions then stay out of context.
- Write short, specific descriptions. `description` plus `when_to_use` is cut at 1,536 characters in the listing anyway. [skills#frontmatter-reference](https://code.claude.com/docs/en/skills#frontmatter-reference)
- Keep `SKILL.md` under 500 lines. Put detail in sibling files and say in `SKILL.md` what each contains and when to read it. [skills#add-supporting-files](https://code.claude.com/docs/en/skills#add-supporting-files)
- Put the most important instructions first: after compaction only the first 5,000 tokens of a re-attached skill are kept. [skills#skill-content-lifecycle](https://code.claude.com/docs/en/skills#skill-content-lifecycle)
- Measure: [measure#measure-what-a-plugin-costs](https://code.claude.com/docs/en/plugins/measure#measure-what-a-plugin-costs).

## Split or combine?

- One plugin per coherent purpose. Users enable and disable whole plugins, so unrelated features in one plugin force an all-or-nothing choice.
- If plugin B can't work without plugin A, declare it in `dependencies` instead of copying A's files. [dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- Hooks are the one component without a namespace: a hook defined both in settings and in a plugin runs twice. Don't duplicate a user's existing hook in your plugin. [create#convert-an-existing-claude-setup](https://code.claude.com/docs/en/plugins/create#convert-an-existing-claude-setup)

## Documentation and release files

- `README.md` at the plugin root with what it does, an install line, and its commands. `claude plugin validate` gives README advice. [cli-reference#advice-on-the-readme](https://code.claude.com/docs/en/plugins/cli-reference#advice-on-the-readme)
- A `CHANGELOG.md` and a `LICENSE` file are good practice, not requirements.
- Versioning and release flow: [distribution.md](distribution.md).

## Sources

- https://code.claude.com/docs/en/plugins/overview
- https://code.claude.com/docs/en/plugins/create
- https://code.claude.com/docs/en/plugins/components
- https://code.claude.com/docs/en/plugins/manifest-reference
- https://code.claude.com/docs/en/plugins/loading
- https://code.claude.com/docs/en/plugins/measure
- https://code.claude.com/docs/en/plugins/dependencies
- https://code.claude.com/docs/en/skills
- https://code.claude.com/docs/en/workflows
