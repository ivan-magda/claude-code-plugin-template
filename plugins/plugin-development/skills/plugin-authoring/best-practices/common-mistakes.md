# Common Plugin Mistakes

Mistakes plugin authors make most often, each with its fix and the doc page behind it. Few of these fail silently: Claude Code reports most of them in `claude plugin validate`, in the **Errors** tab of `/plugin`, in a `<hook name> hook failed` notice, or in the debug log. Check those places before you change anything ([Test and debug](https://code.claude.com/docs/en/plugins/create#test-and-debug)).

Hard rules and full field lists live in the schema files: [plugin-manifest.md](../schemas/plugin-manifest.md), [hooks-schema.md](../schemas/hooks-schema.md), [skill-agent-frontmatter.md](../schemas/skill-agent-frontmatter.md), [marketplace-schema.md](../schemas/marketplace-schema.md).

---

## Layout and manifest

### Components inside `.claude-plugin/`

Only `plugin.json` belongs in `.claude-plugin/`. A `skills/`, `commands/`, or `agents/` directory saved there isn't scanned, so the plugin loads with no components and no error.

```text
my-plugin/
├── .claude-plugin/
│   └── plugin.json        # only the manifest
├── skills/
│   └── review/
│       └── SKILL.md
├── agents/
│   └── reviewer.md
├── hooks/
│   └── hooks.json
└── scripts/
    └── format.sh
```

Move the directories to the plugin root and run `/reload-plugins`. The manifest itself is optional: without it, Claude Code loads the standard layout and names the plugin after the marketplace entry or, with `--plugin-dir`, the directory.
Docs: [Plugin layout](https://code.claude.com/docs/en/plugins/create#plugin-layout), [Plugin loads but its skills are missing](https://code.claude.com/docs/en/plugins/troubleshooting#plugin-loads-but-its-skills-are-missing), [Manifest file](https://code.claude.com/docs/en/plugins/manifest-reference#manifest-file)

### Expecting a root `CLAUDE.md` to load

A `CLAUDE.md` at the plugin root isn't loaded as context, and `claude plugin validate` warns about it. Put instructions in a skill. Put rules that must hold every time in a hook.
Docs: [Standard layout](https://code.claude.com/docs/en/plugins/manifest-reference#standard-layout), [Skills](https://code.claude.com/docs/en/plugins/components#skills)

### Setting a component key and losing the default folder

Manifest keys don't all behave the same:

| Behavior | Keys |
|---|---|
| Replaces the default folder | `commands`, `agents`, `outputStyles`, `workflows`, `experimental.themes`, `experimental.monitors` |
| Adds to the default folder | `skills` |
| Merges with the default file | `hooks`, `mcpServers`, `lspServers` |

Wrong: `"commands": "./extra-commands/"` while `commands/` also has files. Only `extra-commands/` loads, and `/plugin` and `claude plugin list` warn `Default commands/ folder is ignored because the manifest sets "commands"`.

Fix: omit the key when the default folder is enough, or list the default folder too:

```json
{
  "name": "my-plugin",
  "commands": ["./commands/", "./extra-commands/"]
}
```

Listing a default path explicitly is fine and doesn't break discovery.
Docs: [How each key combines with its default location](https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location)

### Component paths that aren't `./`-relative or leave the plugin

Every component path must start with `./`, resolve inside the plugin root, and exist:

| Path | Result |
|---|---|
| `"commands/foo.md"` (no `./`) | Fails validation |
| `"../shared/skills"` | `Path contains ".." which could be a path traversal attempt`; doesn't load (`path escapes plugin directory`) |
| `"/Users/you/my-plugin/agents/a.md"` | Resolves outside the plugin root once installed; doesn't load |
| `".\\agents\\a.md"` | Rejected on macOS and Linux; use forward slashes |
| A symlink that leads outside the plugin | Rejected (links between plugins in one marketplace are the exception) |
| A path that doesn't exist | `Path not found` in validate; `<component> path not found` in `/plugin` |

Two exceptions to the `./` rule: `skills` accepts `"."` for the plugin root, and `mcpServers` accepts an `https://` bundle URL.
Docs: [Path rules](https://code.claude.com/docs/en/plugins/manifest-reference#path-rules), [Containment and existence](https://code.claude.com/docs/en/plugins/manifest-reference#containment-and-existence), [Paths that escape the plugin directory](https://code.claude.com/docs/en/plugins/loading#paths-that-escape-the-plugin-directory)

### Wrong entry type for `agents` or `skills`

- `agents` takes `.md` files only. Directories aren't accepted: list each file, or drop the key and use `agents/`.
- `skills` takes directories only. Pointing at a `SKILL.md` file fails with `Path is a file; skills entries must be directories containing SKILL.md`. Point at the skill's parent directory, or `"."` for a root-level `SKILL.md`.

Docs: [Path-only fields](https://code.claude.com/docs/en/plugins/manifest-reference#path-only-fields), [Plugin loads but its skills are missing](https://code.claude.com/docs/en/plugins/troubleshooting#plugin-loads-but-its-skills-are-missing)

### A plugin name that reads as Anthropic's

`claude plugin validate` errors on a manifest `name` that starts with `claude-`, `anthropic-`, `anthropics-`, or `cc-plugin-`, that is exactly `claude`, `anthropic`, `anthropics`, `claude-code`, or `claude-mods`, or that puts `official` beside `claude` or `anthropic`. A whole word `claude`/`anthropic`/`anthropics` elsewhere in the name, as in `mcp-for-claude`, is a warning. `claude plugin init` and `claude plugin tag` refuse names that draw the error. These rules apply to the plugin name, not to skill names. Use kebab-case; a non-kebab-case name is a validator warning.
Docs: [`name`](https://code.claude.com/docs/en/plugins/manifest-reference#name)

### Unknown or misspelled manifest keys

- An unknown top-level key is stripped and the plugin still loads. `claude plugin validate` warns, so a typo such as `"command"` for `"commands"` shows up there and nowhere else.
- An unknown key inside a `userConfig` option, `channels` entry, `lspServers` config, or `monitors` entry is an error, and the plugin doesn't load.

Docs: [Unrecognized fields](https://code.claude.com/docs/en/plugins/manifest-reference#unrecognized-fields)

### Version-gated fields that lock out older Claude Code

- `engines` requires v2.1.323+. Claude Code v2.0.15 through v2.1.75 reject a manifest that has it with `Unrecognized key`.
- `options` on any `userConfig` field (v2.1.271+) means users on earlier versions can't load the plugin.

Add these only when you accept that floor.
Docs: [Fields](https://code.claude.com/docs/en/plugins/manifest-reference#fields), [Limit a field to fixed options](https://code.claude.com/docs/en/plugins/manifest-reference#limit-a-field-to-fixed-options)

### Pinning `version` and forgetting to bump it

The manifest `version` comes first when Claude Code computes a plugin's version. A pinned `"version": "1.0.0"` keeps every user on the cached copy until you change the string, however many commits you push; `claude plugin update` prints `already at the latest version`. Bump `version` with every release, or leave it out of both the manifest and the marketplace entry so git-hosted plugins track commits.
Docs: [How Claude Code computes the version](https://code.claude.com/docs/en/plugins/loading#how-claude-code-computes-the-version), [Versions and updates](https://code.claude.com/docs/en/plugins/loading#versions-and-updates)

---

## Hooks

### `hooks/hooks.json` without the top-level `"hooks"` key

A hooks file wraps the event map in `"hooks"`. A file with only the event map fails to load (`Couldn't load hooks from <path>` in the **Errors** tab). An inline `hooks` object in `plugin.json` is the opposite: the event map itself, with no wrapper. Invalid JSON, including `//` comments or trailing commas, also drops every hook in the file.

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          { "type": "command", "command": "\"${CLAUDE_PLUGIN_ROOT}/scripts/format.sh\"" }
        ]
      }
    ]
  }
}
```

Docs: [`hooks`](https://code.claude.com/docs/en/plugins/manifest-reference#hooks), [Hooks fail to load](https://code.claude.com/docs/en/plugins/troubleshooting#hooks-fail-to-load)

### Handler without `type`

`type` is required on every handler: `"command"`, `"http"`, `"mcp_tool"`, `"prompt"`, or `"agent"`.
Docs: [Common fields](https://code.claude.com/docs/en/hooks#common-fields)

### Relative or unquoted script paths

- `"command": "./scripts/format.sh"` runs from the hook's current directory, which follows Claude's `cd` and worktrees, not the plugin directory. Use `${CLAUDE_PLUGIN_ROOT}`, which resolves regardless of the working directory.
- `"command": "${CLAUDE_PLUGIN_ROOT}/scripts/format.sh"` without `args` runs through a shell, so a plugin path containing a space is cut at the space. `claude plugin validate` warns about the unquoted variable.

Fix with shell form, quoted:

```json
{ "type": "command", "command": "\"${CLAUDE_PLUGIN_ROOT}/scripts/format.sh\"" }
```

Or exec form, where each `args` element is one argument with no shell and no quoting:

```json
{ "type": "command", "command": "bash", "args": ["${CLAUDE_PLUGIN_ROOT}/scripts/format.sh"] }
```

Docs: [Hook handler fields](https://code.claude.com/docs/en/hooks#hook-handler-fields), [Exec form and shell form](https://code.claude.com/docs/en/hooks#exec-form-and-shell-form), [Quoting and path separators](https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators)

### `${user_config.*}` in a shell-form command

Shell-form hook commands, monitor commands, and MCP `headersHelper` reject `${user_config.*}`, and the component fails with an error instead of running. In a hook, switch to exec form (`args`), or read `$CLAUDE_PLUGIN_OPTION_<KEY>` (key uppercased) from the environment.
Docs: [Fields that run through a shell](https://code.claude.com/docs/en/plugins/manifest-reference#fields-that-run-through-a-shell), [Reference a saved value](https://code.claude.com/docs/en/plugins/manifest-reference#reference-a-saved-value)

### Script not executable, or interpreter missing

A shell-form hook that can't start doesn't block anything. You get a `<hook name> hook failed` notice with the shell's error under it, such as `No such file or directory` or `/bin/sh: node: command not found`, and the debug log records `failed to start`. Run `chmod +x scripts/*.sh`, check the path, and make sure the interpreter is on the `PATH` of the shell that starts `claude`. Test a script by piping sample JSON into it and checking `$?`.
Docs: [Hook error in output](https://code.claude.com/docs/en/hooks-guide#hook-error-in-output), [`hook failed` notices](https://code.claude.com/docs/en/plugins/troubleshooting#hook-failed-notices-in-the-transcript)

### Exiting 1 to block

Exit code 1 without valid JSON is a non-blocking error: the tool call goes ahead. To block, exit 2 with the reason on stderr, or exit 0 with a JSON decision.
Docs: [Exit code output](https://code.claude.com/docs/en/hooks#exit-code-output), [Other exit codes](https://code.claude.com/docs/en/hooks#other-exit-codes)

### Wrong assumptions about timeouts and failures

- Default `timeout` is 600 seconds for `command`, `http`, and `mcp_tool`; 30 for `prompt`; 60 for `agent`. It drops to 30 on `UserPromptSubmit`, `PreModelSwitch`, and `PostModelSwitch`, and to 10 on `MessageDisplay`. Setting `"timeout": 120` shortens the limit. Set `timeout` to bound a hook, not to "give it more time".
- A timed-out hook is canceled and its output discarded. On `PreToolUse`, a failed or timed-out hook doesn't block the call. For a policy hook that must fail closed, set `"onFailure": "block"` (v2.1.295+; on `mcp_tool` hooks, v2.1.328+).
- `SessionEnd` hooks share a 1.5-second budget. Timeouts set on plugin-provided hooks don't raise it. Keep `SessionEnd` work tiny.

Docs: [Common fields](https://code.claude.com/docs/en/hooks#common-fields), [Timeouts](https://code.claude.com/docs/en/hooks#timeouts), [Block the action when a hook fails](https://code.claude.com/docs/en/hooks#block-the-action-when-a-hook-fails), [SessionEnd](https://code.claude.com/docs/en/hooks#sessionend)

### Matchers that never match

- Event names and matchers are case-sensitive: `"write"` doesn't match `Write`, and `posttooluse` isn't an event.
- A matcher of only letters, digits, `_`, `-`, spaces, `,`, and `|` is an exact name or list (`Edit|Write`, `Edit, Write`). Anything else is an unanchored regex: `Edit.*` also matches `NotebookEdit`. Use `^Edit$` for a whole-name regex.
- Tools from the plugin's own MCP server are named `mcp__plugin_<plugin>_<server>__<tool>`. A matcher on the bare server key never fires. Use `mcp__plugin_my-plugin_db__.*`.
- The plugin's own subagents on `SubagentStart`/`SubagentStop`: `^my-plugin:reviewer$`.
- A `matcher` on an event without matcher support, such as `UserPromptSubmit` or `Stop`, is ignored. A handler with `if` on an event other than `PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PermissionRequest`, `PermissionDenied`, or `PreSkillShellCommand` never runs.
- On macOS, Linux, and WSL, Glob and Grep aren't in the default tool set. Claude searches with `find` and `grep` through Bash, so those searches reach hooks as `Bash` calls, not `Glob`/`Grep`.

Docs: [Matcher patterns](https://code.claude.com/docs/en/hooks#matcher-patterns), [Match MCP tools](https://code.claude.com/docs/en/hooks#match-mcp-tools), [Hook loads but never fires](https://code.claude.com/docs/en/plugins/troubleshooting#hook-loads-but-never-fires), [Glob tool behavior](https://code.claude.com/docs/en/tools-reference#glob-tool-behavior)

### JSON output that has no effect

- Anything printed before the JSON, often an `echo` in a shell profile, makes stdout plain text. The debug log shows `Hook output does not start with {`.
- `permissionDecision` and `additionalContext` belong inside `hookSpecificOutput`. At the top level they're ignored without an error (debug log: `Hook JSON output had unrecognized keys`).
- Build JSON with `jq` or another encoder, not string concatenation.

Docs: [Hook JSON has no effect](https://code.claude.com/docs/en/hooks-guide#hook-json-has-no-effect), [JSON output](https://code.claude.com/docs/en/hooks#json-output)

### A `Stop` hook that blocks forever

A `Stop` hook that always blocks keeps Claude working until Claude Code overrides it after eight consecutive blocks. Read `stop_hook_active` from the input and exit 0 when it's `true`.
Docs: [Stop hook hits the block cap](https://code.claude.com/docs/en/hooks-guide#stop-hook-hits-the-block-cap)

### Hooks that run twice or not at all

- Hooks have no plugin prefix. A hook that is in both your settings file and the plugin's `hooks/hooks.json` runs twice. Remove the settings copy after moving it into the plugin.
- When two enabled plugins share a manifest name, only one registers its `hooks/hooks.json` hooks. The plugin's details in `/plugin` say `Its hooks.json hooks do not run`.
- Managed `allowManagedHooksOnly` blocks plugin hooks unless managed settings force-enable the plugin.

Docs: [Convert an existing `.claude/` setup](https://code.claude.com/docs/en/plugins/create#convert-an-existing-claude-setup), [Hooks when two enabled plugins share a name](https://code.claude.com/docs/en/plugins/loading#hooks-when-two-enabled-plugins-share-a-name), [Hook locations](https://code.claude.com/docs/en/hooks#hook-locations)

### Expecting a mod's JavaScript hook to fail closed

A mod hook that throws, times out, or returns the wrong shape before calling `next` is skipped, and the next handler runs. Attach a `.catch` handler to decide what happens instead.
Docs: [Handle a hook that fails](https://code.claude.com/docs/en/plugins/mods/events#handle-a-hook-that-fails), [Troubleshoot a mod](https://code.claude.com/docs/en/plugins/mods/troubleshoot)

---

## Paths, state, and environment

### Writing state into `${CLAUDE_PLUGIN_ROOT}`

`${CLAUDE_PLUGIN_ROOT}` points at a per-version cache directory, so it changes on every update. Write `node_modules`, caches, and generated files to `${CLAUDE_PLUGIN_DATA}` (`~/.claude/plugins/data/<id>/`), which survives updates.
Docs: [Environment variables](https://code.claude.com/docs/en/plugins/manifest-reference#environment-variables), [Reference plugin paths and store data](https://code.claude.com/docs/en/plugins/components#reference-plugin-paths-and-store-data)

### Reading files outside the plugin directory

A plugin that works with `--plugin-dir` can fail after install. Installed marketplace plugins are copied into the cache, and files outside the plugin directory, such as `../shared-utils`, aren't copied. Move shared files inside the plugin, and reference bundled files through `${CLAUDE_PLUGIN_ROOT}`, never through your source checkout's path.
Docs: [Files the plugin references outside its directory aren't found](https://code.claude.com/docs/en/plugins/troubleshooting#files-the-plugin-references-outside-its-directory-arent-found), [In-place and copied plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins)

### Expecting `$CLAUDE_PLUGIN_ROOT` in the Bash tool

The plugin variables aren't in the environment of commands Claude runs through the Bash tool. In skill, command, and agent content, write `${CLAUDE_PLUGIN_ROOT}` in the Markdown body, and Claude Code substitutes the path when it loads the content.
Docs: [Where each variable resolves](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)

---

## Skills, commands, and agents

### Believing a skill's `name` must match its directory

`name` is optional and defaults to the directory name. In a plugin skill, `name` replaces the last segment of the command: `skills/review/SKILL.md` with `name: fancy` runs as `/my-plugin:fancy`. Nothing requires the two to match. The exception is a `SKILL.md` at the plugin root: set `name`, or a marketplace install names the skill after its cache directory.
Docs: [How a skill gets its command name](https://code.claude.com/docs/en/skills#how-a-skill-gets-its-command-name), [Skills](https://code.claude.com/docs/en/plugins/components#skills)

### Applying the wrong name rules to skills

Claude Code refuses skill and command names that contain control or zero-width characters, private-use characters, direction-changing characters, blanks other than single spaces between words, or `<` and `>`. It doesn't reserve `claude` or `anthropic` in skill names. Those words are restricted in plugin names (see above). Uploads to claude.ai and the Skills API follow the separate Agent Skills spec.
Docs: [Characters a skill name can't hold](https://code.claude.com/docs/en/skills#characters-a-skill-name-cant-hold), [Using skill frontmatter outside Claude Code](https://code.claude.com/docs/en/skills#using-skill-frontmatter-outside-claude-code)

### A description that never triggers the skill

- Claude matches requests against `description` (plus `when_to_use`). Say what the skill does and when to use it, in words users would type, with the key use case first.
- The combined text is cut at 1,536 characters. With many skills installed, Claude Code drops descriptions to fit the listing budget, starting with the least-used skills.
- With no `description`, Claude Code uses the first non-empty line of the body.

Docs: [Frontmatter reference](https://code.claude.com/docs/en/skills#frontmatter-reference), [Skill not triggering](https://code.claude.com/docs/en/skills#skill-not-triggering), [Skill descriptions are cut short](https://code.claude.com/docs/en/skills#skill-descriptions-are-cut-short)

### Getting invocation control backwards

- `disable-model-invocation: true` stops Claude from invoking the skill on its own. If you copied it from a template, Claude never uses the skill unprompted.
- A skill with side effects, such as deploy or send, without `disable-model-invocation: true` can be run by Claude whenever it decides the moment fits.
- `user-invocable: false` hides the skill from the `/` menu. Use it for background knowledge only.

Docs: [Control who invokes a skill](https://code.claude.com/docs/en/skills#control-who-invokes-a-skill), [Skill loads but Claude never invokes the skill](https://code.claude.com/docs/en/plugins/troubleshooting#skill-loads-but-claude-never-invokes-the-skill)

### Broken or misspelled frontmatter

Frontmatter is read only when `---` is the file's first line. YAML that doesn't parse loads the skill with no fields set, so `/name` works but Claude can't match the description. A misspelled field name is ignored without an error. `claude plugin validate` reports `No frontmatter block found` and `YAML frontmatter failed to parse`.
Docs: [Frontmatter reference](https://code.claude.com/docs/en/skills#frontmatter-reference), [`claude plugin validate` reports errors](https://code.claude.com/docs/en/plugins/troubleshooting#claude-plugin-validate-reports-errors)

### One huge `SKILL.md`

Keep `SKILL.md` under 500 lines and move reference material into supporting files that `SKILL.md` links to. After compaction, Claude Code re-attaches only the first 5,000 tokens of each invoked skill (25,000 combined), so put the critical instructions near the top.
Docs: [Add supporting files](https://code.claude.com/docs/en/skills#add-supporting-files), [Skill content lifecycle](https://code.claude.com/docs/en/skills#skill-content-lifecycle)

### Starting new work in `commands/`

`commands/` still works, but it's the older form. A skill runs by name the same way and can carry supporting files. Use `skills/<name>/SKILL.md` for new plugins, and add `disable-model-invocation: true` for user-only actions.
Docs: [Commands](https://code.claude.com/docs/en/plugins/components#commands)

### Plugin agent fields that are ignored

Plugin agents ignore `permissionMode`, `hooks`, `mcpServers`, and `initialPrompt`. Ship hooks in `hooks/hooks.json` and servers in `.mcp.json`. Frontmatter that doesn't parse loads the agent named after its file, with description `Agent from <plugin> plugin`.
Docs: [Frontmatter fields in plugin agents](https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents)

### Listing `Glob`/`Grep` with `Bash` in an agent's `tools`

On macOS, Linux, and WSL, a subagent gets the Glob and Grep tools back only when its `tools` field lists them and leaves out `Bash`. With `Bash` in the list, the agent searches through Bash.
Docs: [Glob tool behavior](https://code.claude.com/docs/en/tools-reference#glob-tool-behavior)

---

## Marketplace entries

### Entry name differs from the manifest name

The two names can differ, but users then get confused: the entry name is the install id (`<entry>@<marketplace>`), the `enabledPlugins` key, and the cache directory name, while the manifest name is the namespace for skills and agents. Installing by the manifest name fails with `Plugin "<manifest-name>" not found in marketplace "<marketplace>"`. Keep them the same.
Docs: [Keep the entry name and the manifest name the same](https://code.claude.com/docs/en/plugins/create-marketplace#keep-the-entry-name-and-the-manifest-name-the-same), [Entry name and manifest name](https://code.claude.com/docs/en/plugins/loading#entry-name-and-manifest-name)

### Wrong relative `source`

- A string source must start with `./`, otherwise `plugins.i.source: Invalid string: must start with "./"`. Absolute paths fail this too.
- Paths resolve from the marketplace root, the directory that contains `.claude-plugin/`, not from `.claude-plugin/`. `..` fails validation.
- A path to a missing directory passes validation and fails at install with `Source path does not exist: <path>`.
- In a marketplace users add by `https://.../marketplace.json` URL, relative sources can't resolve. Use `github`, `git-subdir`, or another object source.

```json
{ "name": "my-plugin", "source": "./plugins/my-plugin" }
```

Docs: [Write relative paths from the marketplace root](https://code.claude.com/docs/en/plugins/create-marketplace#write-relative-paths-from-the-marketplace-root), [Relative path plugin source](https://code.claude.com/docs/en/plugins/marketplace-reference#relative-path-plugin-source), [Validation messages](https://code.claude.com/docs/en/plugins/marketplace-reference#validation-messages)

### `strict: false` with component fields in the entry

If the plugin has its own `plugin.json`, an entry with `strict: false` that also declares `commands`, `agents`, `skills`, `hooks`, `outputStyles`, or `themes` fails with `Plugin <name> has conflicting manifests`. Remove those fields from the entry, or leave `strict` at its default `true`.
Docs: [Strict mode](https://code.claude.com/docs/en/plugins/marketplace-reference#strict-mode)

### `version` in both the entry and `plugin.json`

When they disagree, `plugin.json` wins at install time and validation warns `Entry declares version "x" but <path>/plugin.json says "y"`. Set it in one place.
Docs: [Validation messages](https://code.claude.com/docs/en/plugins/marketplace-reference#validation-messages)

---

## Testing workflow

### Skipping `claude plugin validate`

Run `claude plugin validate <plugin-dir>` after every change. It checks the manifest, `hooks/hooks.json` syntax, `.mcp.json`, and the frontmatter of every skill, agent, and command. Exit 0 means pass, 1 means errors (or warnings with `--strict`), and 2 means the validator itself failed. `--json` gives a machine-readable report. It doesn't check a root-level `SKILL.md`. From a marketplace directory it doesn't open the component files of the plugins it lists, so validate each plugin directory as well. `/plugin-development:validate` runs it and adds extra checks.
Docs: [plugin validate](https://code.claude.com/docs/en/plugins/cli-reference#plugin-validate), [Validate a directory](https://code.claude.com/docs/en/plugins/cli-reference#validate-a-directory)

### Pointing `--plugin-dir` at a marketplace root

`--plugin-dir` takes a plugin root, the directory with `.claude-plugin/plugin.json` and `skills/`. At a marketplace root, Claude Code doesn't read `marketplace.json`, and nothing under `plugins/` loads, with no error. Use `claude --plugin-dir ./my-marketplace/plugins/my-plugin`. On v2.1.265+ you can also pass a folder whose subfolders are plugins.
Docs: [`--plugin-dir` at a marketplace root](https://code.claude.com/docs/en/plugins/troubleshooting#plugin-dir-at-a-marketplace-root-doesnt-load-the-plugins-under-plugins), [Load a folder of plugins](https://code.claude.com/docs/en/plugins/create#load-a-folder-of-plugins)

### Edits that don't show up

- Run `/reload-plugins` after editing a plugin loaded with `--plugin-dir`, or loaded in place from a local-path marketplace.
- An installed copy from any other marketplace is a cached copy. It changes only when the computed version changes.
- A `--plugin-dir` plugin replaces an installed plugin with the same manifest name, silently, for that session. If you're testing the installed copy, don't also pass `--plugin-dir`.

Docs: [In-place and copied plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins), [Name conflicts](https://code.claude.com/docs/en/plugins/loading#name-conflicts), [/reload-plugins](https://code.claude.com/docs/en/plugins/cli-reference#reload-plugins)

---

## Quick diagnostic

| Symptom | Likely causes | Check |
|---|---|---|
| Plugin missing from `/plugin` **Installed** | Not installed or not enabled; loaded mid-session | `claude plugin list`; `/reload-plugins` ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#plugin-doesnt-appear-or-its-skills-dont-show-up)) |
| Plugin loads, skills or commands missing | Components inside `.claude-plugin/`; manifest `commands` key replaces `commands/`; `skills` entry points at a file; refused name characters | `/plugin` **Errors** tab and plugin details; `claude plugin validate` ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#plugin-loads-but-its-skills-are-missing)) |
| Custom `commands` path loads nothing | Directory has no `.md` files or `SKILL.md` subfolders | Debug log: `Warning: No commands found in plugin` ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#warning-no-commands-found-in-plugin-custom-directory)) |
| Hooks don't load | Missing `"hooks"` wrapper; invalid JSON; bad path | **Errors** tab: `Couldn't load hooks from` ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#hooks-fail-to-load)) |
| Hook loads, never fires | Event or matcher case; regex vs exact; MCP tool name; same-named plugin | Debug log `Hooks:` lines ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#hook-loads-but-never-fires)) |
| `hook failed` notice | Not executable; interpreter missing; path cut at a space; exit code not 0/2 | Stderr under the notice ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#hook-failed-notices-in-the-transcript)) |
| Skill never auto-invoked | `disable-model-invocation: true`; weak or truncated description; broken YAML | `What skills are available?`; `claude --debug` ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#skill-loads-but-claude-never-invokes-the-skill)) |
| Works with `--plugin-dir`, fails after install | Files outside the plugin; hard-coded source paths | Use `${CLAUDE_PLUGIN_ROOT}` ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#files-the-plugin-references-outside-its-directory-arent-found)) |
| `not found in marketplace` on install | Installed by manifest name; stale catalog | `/plugin marketplace update <name>`; name from **Discover** ([doc](https://code.claude.com/docs/en/plugins/troubleshooting#plugin-not-found-in-marketplace)) |
| Users don't get updates | Pinned `version` not bumped | [How Claude Code computes the version](https://code.claude.com/docs/en/plugins/loading#how-claude-code-computes-the-version) |

## Prevention checklist

```text
[ ] Only plugin.json inside .claude-plugin/; components at the plugin root
[ ] New user actions and knowledge are skills/<name>/SKILL.md, not commands/
[ ] Manifest component keys: replace-type keys list the default folder too, or are omitted
[ ] Every manifest path starts with ./, stays inside the plugin, and exists
[ ] hooks/hooks.json has the top-level "hooks" key; every handler has "type"
[ ] ${CLAUDE_PLUGIN_ROOT} is quoted in shell form, or the hook uses exec form (args)
[ ] Hook scripts are executable; policy hooks exit 2 (or set onFailure: "block")
[ ] Matchers use exact tool names; plugin MCP tools use mcp__plugin_<plugin>_<server>__
[ ] State goes to ${CLAUDE_PLUGIN_DATA}, never ${CLAUDE_PLUGIN_ROOT}
[ ] Skill descriptions say what and when, key use case first
[ ] Side-effecting skills set disable-model-invocation: true
[ ] Plugin agents use only supported frontmatter fields
[ ] Marketplace entry name equals the plugin.json name; source starts with ./
[ ] version is bumped on release, or omitted everywhere
[ ] claude plugin validate <plugin-dir> passes (add --strict in CI)
[ ] Tested with claude --plugin-dir <plugin-dir> and /reload-plugins
```

## Sources

- [Create a plugin](https://code.claude.com/docs/en/plugins/create)
- [Plugin manifest reference](https://code.claude.com/docs/en/plugins/manifest-reference)
- [Add components to a plugin](https://code.claude.com/docs/en/plugins/components)
- [Plugin loading reference](https://code.claude.com/docs/en/plugins/loading)
- [Troubleshoot plugins](https://code.claude.com/docs/en/plugins/troubleshooting)
- [Plugin commands reference](https://code.claude.com/docs/en/plugins/cli-reference)
- [Create a marketplace](https://code.claude.com/docs/en/plugins/create-marketplace)
- [Marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference)
- [Hooks reference](https://code.claude.com/docs/en/hooks)
- [Automate actions with hooks](https://code.claude.com/docs/en/hooks-guide)
- [Extend Claude with skills](https://code.claude.com/docs/en/skills)
- [Tools reference](https://code.claude.com/docs/en/tools-reference)
- [React to events with a mod](https://code.claude.com/docs/en/plugins/mods/events)
