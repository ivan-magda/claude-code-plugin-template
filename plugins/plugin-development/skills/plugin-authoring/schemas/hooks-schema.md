# Hooks Schema (plugin hooks)

How a plugin declares hooks, what each event and handler field does, and how hooks report results. This is a plugin-author digest of the official [hooks reference](https://code.claude.com/docs/en/hooks) and [hooks guide](https://code.claude.com/docs/en/hooks-guide). When the two disagree with this file, the docs win.

Related files: [plugin-manifest.md](plugin-manifest.md) (path variables, `userConfig`, the manifest `hooks` key), [skill-agent-frontmatter.md](skill-agent-frontmatter.md) (hooks in skill frontmatter), [other-components.md](other-components.md) (mods, MCP servers).

---

## Where plugin hooks live

| Location | Shape | Notes |
|---|---|---|
| `hooks/hooks.json` at the plugin root | Top-level `"hooks"` key wrapping the event map. Optional top-level `"description"` | Loads by default. Not inside `.claude-plugin/`. Same shape as the `hooks` object in `settings.json`, so you can copy a settings hook in unchanged |
| Manifest `hooks` key in `plugin.json` | A `.json` file path, an inline object, or an array mixing both | Merges with `hooks/hooks.json`, which still loads. A hooks file must have the `"hooks"` wrapper or it fails to load. An inline object is the event map itself, with no wrapper |
| Skill frontmatter (`hooks:`) | Same structure, in YAML | Registered once the skill is invoked; see [skill-agent-frontmatter.md](skill-agent-frontmatter.md) |
| Plugin agent frontmatter | Not supported | Plugin agents ignore `hooks` (and `mcpServers`, `permissionMode`, `initialPrompt`). Put the hooks in `hooks/hooks.json` |

Sources: [components#hooks](https://code.claude.com/docs/en/plugins/components#hooks), [manifest-reference#hooks](https://code.claude.com/docs/en/plugins/manifest-reference#hooks), [manifest-reference#how-each-key-combines-with-its-default-location](https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location), [hooks#reference-scripts-by-path](https://code.claude.com/docs/en/hooks#reference-scripts-by-path), [components#frontmatter-fields-in-plugin-agents](https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents).

How plugin hooks behave at runtime:

- **When they fire**: Claude Code registers a plugin's hooks when a session loads the plugin. They fire on their events from then on, whether or not any of the plugin's skills or commands are used. Narrow them with `matcher` and `if`. ([components#when-plugin-hooks-fire](https://code.claude.com/docs/en/plugins/components#when-plugin-hooks-fire))
- **Merging**: an enabled plugin's hooks merge with the user's and project's hooks. If the same handler is defined in several settings files it runs once, but a plugin's copy stays separate, so the same handler in a plugin and in settings runs twice. ([hooks#reference-scripts-by-path](https://code.claude.com/docs/en/hooks#reference-scripts-by-path), [hooks#hook-handler-fields](https://code.claude.com/docs/en/hooks#hook-handler-fields))
- **Subagents**: plugin hooks also run inside subagents. Tool events there carry `agent_id` and `agent_type`. ([hooks#hook-locations](https://code.claude.com/docs/en/hooks#hook-locations))
- **Parallel execution**: all matching hooks for an event run in parallel. More than 12 prompt or agent hooks queue, and each queued hook's `timeout` starts when it starts. ([hooks#hook-handler-fields](https://code.claude.com/docs/en/hooks#hook-handler-fields))
- **Two enabled plugins with the same manifest name**: only one registers its `hooks/hooks.json` hooks (the managed-enabled copy, otherwise the first loaded). In v2.1.296+, `/plugin` shows a note starting `Its hooks.json hooks do not run`. ([loading#hooks-when-two-enabled-plugins-share-a-name](https://code.claude.com/docs/en/plugins/loading#hooks-when-two-enabled-plugins-share-a-name))
- **Managed lockdown**: with `allowManagedHooksOnly` in managed settings, plugin hooks are blocked unless the plugin is force-enabled in managed `enabledPlugins`. `disableAllHooks` turns all hooks off. ([hooks#hook-locations](https://code.claude.com/docs/en/hooks#hook-locations), [hooks#disable-or-remove-hooks](https://code.claude.com/docs/en/hooks#disable-or-remove-hooks))
- **Marketplace entries**: if a marketplace entry has no `plugin.json`, its `hooks` must be an inline object. If `plugin.json` exists and `strict` is unset or `true`, the entry's matchers for an event replace the manifest's matchers for that event. See [marketplace-schema.md](marketplace-schema.md). ([manifest-reference#how-entry-fields-combine-with-pluginjson](https://code.claude.com/docs/en/plugins/manifest-reference#how-entry-fields-combine-with-pluginjson))

**Mods.** A plugin can also register hooks as JavaScript functions that run inside Claude Code and can draw UI. Listing a module under a `modules` key in the same `hooks/hooks.json` makes the plugin a mod. Mod hooks use different event names and a middleware API. They are covered in [other-components.md](other-components.md) and [React to events with a mod](https://code.claude.com/docs/en/plugins/mods/events), not here. ([components#hooks](https://code.claude.com/docs/en/plugins/components#hooks), [mods/create#write-a-mod-yourself](https://code.claude.com/docs/en/plugins/mods/create#write-a-mod-yourself))

---

## File format

Configuration has three levels: **hook event** → **matcher group** (optional `matcher` + required `hooks` array) → **hook handler**. ([hooks#configuration](https://code.claude.com/docs/en/hooks#configuration))

```json
{
  "description": "Format files after edits and guard Bash commands",
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          {
            "type": "command",
            "command": "\"${CLAUDE_PLUGIN_ROOT}/scripts/format.sh\"",
            "timeout": 30
          }
        ]
      }
    ],
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "if": "Bash(rm *)",
            "command": "${CLAUDE_PLUGIN_ROOT}/scripts/block-rm.sh",
            "args": []
          }
        ]
      }
    ]
  }
}
```

- Each event is a sibling key inside the one `hooks` object. ([hooks-guide#set-up-your-first-hook](https://code.claude.com/docs/en/hooks-guide#set-up-your-first-hook))
- Event names are case-sensitive (`PostToolUse`, not `postToolUse`). ([troubleshooting#hook-loads-but-never-fires](https://code.claude.com/docs/en/plugins/troubleshooting#hook-loads-but-never-fires))
- JSON only: no comments, no trailing commas. ([hooks-guide#hooks-shows-no-hooks-configured](https://code.claude.com/docs/en/hooks-guide#hooks-shows-no-hooks-configured))
- The first handler above uses **shell form** with the path in double quotes. The second uses **exec form** (`args` present). Both are valid; see [Command handlers](#command-handlers).

Inline in `plugin.json` (no `"hooks"` wrapper inside the value):

```json
{
  "name": "my-plugin",
  "hooks": [
    "./config/extra-hooks.json",
    {
      "PostToolUse": [
        {
          "matcher": "Write|Edit",
          "hooks": [
            { "type": "command", "command": "\"${CLAUDE_PLUGIN_ROOT}\"/scripts/format.sh" }
          ]
        }
      ]
    }
  ]
}
```

Source: [manifest-reference#hooks](https://code.claude.com/docs/en/plugins/manifest-reference#hooks).

---

## Matchers

How a `matcher` string is evaluated depends on its characters ([hooks#matcher-patterns](https://code.claude.com/docs/en/hooks#matcher-patterns)):

| Matcher value | Evaluated as | Example |
|---|---|---|
| `"*"`, `""`, or omitted | Match all | Fires on every occurrence |
| Only letters, digits, `_`, `-`, spaces, `,`, `\|` | Exact string, or a list of exact strings split on `\|` or `,` | `Edit\|Write` and `Edit, Write` both match exactly those two tools |
| Any other character | JavaScript regex, unanchored (`RegExp.prototype.test`) | `Edit.*` also matches `NotebookEdit`; use `^Edit$` for a whole-string match |

- Matching is case-sensitive. ([hooks-guide#hook-not-firing](https://code.claude.com/docs/en/hooks-guide#hook-not-firing))
- `FileChanged` and `StopFailure` use a narrower exact-match set (letters, digits, `_`, `|`). A hyphen, space, or comma there forces the regex path. ([hooks#matcher-patterns](https://code.claude.com/docs/en/hooks#matcher-patterns))
- A `matcher` on an event without matcher support is silently ignored. ([hooks#matcher-patterns](https://code.claude.com/docs/en/hooks#matcher-patterns))

### Matching tools, MCP tools, and plugin subagents

| Target | Matcher | Notes |
|---|---|---|
| Built-in tools | `Bash`, `PowerShell`, `Edit`, `Write`, `Read`, `Glob`, `Grep`, `Agent`, `Workflow`, `WebFetch`, `WebSearch`, `AskUserQuestion`, `ExitPlanMode` | The subagent tool is `Agent`. `EndConversation` calls never fire PreToolUse or PostToolUse ([hooks#pretooluse](https://code.claude.com/docs/en/hooks#pretooluse)) |
| Shell commands on any platform | `Bash\|PowerShell` | On Windows without Git Bash, PowerShell runs the shell commands ([hooks#how-a-hook-resolves](https://code.claude.com/docs/en/hooks#how-a-hook-resolves)) |
| All tools from one MCP server | `mcp__memory__.*` | The `.*` is required. `mcp__memory` is an exact string and matches no tool ([hooks#match-mcp-tools](https://code.claude.com/docs/en/hooks#match-mcp-tools)) |
| Your plugin's own MCP tools | `mcp__plugin_<plugin>_<server>__<tool>`, e.g. `mcp__plugin_my-plugin_db__.*` | A matcher on the bare server key never fires. Use the same scoped name in `if` ([hooks#match-mcp-tools](https://code.claude.com/docs/en/hooks#match-mcp-tools), [components#server-names-tool-names-and-reloads](https://code.claude.com/docs/en/plugins/components#server-names-tool-names-and-reloads)) |
| Your plugin's subagents (`SubagentStart`/`SubagentStop`) | `^my-plugin:reviewer$` | The agent type is plugin-scoped. The colon puts it on the regex path, so anchor it ([hooks#subagentstart](https://code.claude.com/docs/en/hooks#subagentstart)) |
| Monitor commands | `Bash\|Monitor`, `.*`, or no matcher | In v2.1.314+, a `Bash` matcher on PreToolUse/PermissionRequest also runs for Monitor commands, but its `allow` and `updatedInput` have no effect there. Include `Monitor` to allow or rewrite ([hooks#match-monitor-commands](https://code.claude.com/docs/en/hooks#match-monitor-commands)) |

### The `if` field

`if` filters one handler by tool name **and** arguments, in [permission rule syntax](https://code.claude.com/docs/en/permissions#permission-rule-syntax), for example `"Bash(git *)"` or `"Edit(*.ts)"`. ([hooks#common-fields](https://code.claude.com/docs/en/hooks#common-fields), [hooks-guide#filter-by-tool-name-and-arguments-with-the-if-field](https://code.claude.com/docs/en/hooks-guide#filter-by-tool-name-and-arguments-with-the-if-field))

- It is evaluated only on `PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PermissionRequest`, `PermissionDenied`, and `PreSkillShellCommand`. **On any other event, a handler with `if` set never runs.**
- One rule per handler. There is no `&&`, `||`, or list syntax; use a separate handler per condition.
- A pattern in parentheses works after `Bash`, `PowerShell`, `Monitor` (command), `Read`, `Edit`, `Write`, `NotebookEdit` (file path), `Grep`, `Glob` (`pattern`). Other tools take the bare name.
- `Edit(src/**)` matches only `src` in the working directory; use `Edit(**/src/**)` for any depth.
- Bash matching is best-effort: subcommands, `$()`, and backticks are checked, and if the input can't be split the hook runs anyway. Use permission rules, not hooks, for hard allow or deny. ([hooks#how-if-patterns-match-bash-commands](https://code.claude.com/docs/en/hooks#how-if-patterns-match-bash-commands))

---

## Handler types and fields

Five handler types: `command`, `http`, `mcp_tool`, `prompt`, `agent` (agent hooks are experimental). ([hooks#hook-handler-fields](https://code.claude.com/docs/en/hooks#hook-handler-fields))

### Common fields (all types)

| Field | Type | Required | Default | Notes |
|---|---|---|---|---|
| `type` | string | yes | - | `"command"`, `"http"`, `"mcp_tool"`, `"prompt"`, `"agent"` |
| `if` | string | no | - | One permission rule; tool events only (see above) |
| `timeout` | number (seconds) | no | 600 for `command`/`http`/`mcp_tool`; 30 for `prompt`; 60 for `agent` | Default lowered to 30 on `UserPromptSubmit`, `Interrupt`, `PreModelSwitch`, `PostModelSwitch`, and to 10 on `MessageDisplay` ([hooks#timeouts](https://code.claude.com/docs/en/hooks#timeouts)). `SessionEnd` hooks share a 1.5 s budget. Not enforced on a running `async` hook |
| `statusMessage` | string | no | - | Custom spinner text while the hook runs |
| `once` | boolean | no | - | Removes the hook after its first successful run. Honored only in skill frontmatter; ignored in settings files and agent frontmatter |

Source: [hooks#common-fields](https://code.claude.com/docs/en/hooks#common-fields).

### Command handlers

| Field | Type | Required | Notes |
|---|---|---|---|
| `command` | string | yes | Shell command (shell form), or the executable to spawn (exec form) |
| `args` | string[] | no | Present → exec form: no shell, each element is one argument. `[]` is valid |
| `async` | boolean | no | Run in the background; can't block or decide. See [Async hooks](#async-hooks) |
| `asyncRewake` | boolean | no | Run in the background; on exit 2, wake Claude and show stderr (or stdout if stderr is empty) as a system reminder |
| `shell` | string | no | `"bash"` (Git Bash on Windows, `sh` on macOS/Linux) or `"powershell"`. Ignored when `args` is set |
| `onFailure` | string | no | `"continue"` or `"block"`. v2.1.295+. See [Block when a hook fails](#block-when-a-hook-fails) |

Source: [hooks#command-hook-fields](https://code.claude.com/docs/en/hooks#command-hook-fields).

**Shell form vs exec form** ([hooks#exec-form-and-shell-form](https://code.claude.com/docs/en/hooks#exec-form-and-shell-form), [manifest-reference#quoting-and-path-separators](https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators)):

- **Shell form** (no `args`): the string runs through `sh -c` (macOS/Linux), Git Bash (Windows), or PowerShell (Windows without Git Bash). Use it for pipes, `&&`, redirects. **Wrap every path placeholder in double quotes**: `"command": "\"${CLAUDE_PLUGIN_ROOT}/scripts/x.sh\""`. `claude plugin validate` warns about an unquoted variable in a shell-form hook (unless `shell` is `"powershell"`).
- **Exec form** (`args` present): `command` is spawned directly, and placeholders are substituted as plain strings with no quoting needed. The hooks reference recommends it for any hook that references a path placeholder: `"command": "${CLAUDE_PLUGIN_ROOT}/scripts/x.sh", "args": []`, or `"command": "node", "args": ["${CLAUDE_PLUGIN_ROOT}/scripts/x.js"]`.
- On Windows, exec form needs a real executable (`.exe`). `.cmd`/`.bat` shims need shell form, or `node` plus the script path.
- A bare `command` containing whitespace together with `args` logs a warning, because the spawn fails. Move the extra tokens into `args`.

### HTTP handlers

| Field | Required | Notes |
|---|---|---|
| `url` | yes | Receives a POST with the hook's JSON input (`Content-Type: application/json`). With the Bash sandbox on, add the host to `sandbox.network.allowedDomains` |
| `headers` | no | Values may interpolate `$VAR` / `${VAR}`, but only variables listed in `allowedEnvVars` |
| `allowedEnvVars` | no | Required for any header interpolation. Unlisted variables become empty strings |
| `onFailure` | no | `"continue"` or `"block"`, v2.1.295+ |

The response body uses the same JSON output format as command stdout. A 2xx empty body means success. A 2xx JSON object is parsed. Any other 2xx body, a non-2xx status, or a connection failure is a non-blocking error. Admins can restrict HTTP hooks with `allowedHttpHookUrls` and `httpHookAllowedEnvVars`. ([hooks#http-hook-fields](https://code.claude.com/docs/en/hooks#http-hook-fields), [hooks#http-response-handling](https://code.claude.com/docs/en/hooks#http-response-handling), [hooks#limit-http-hooks](https://code.claude.com/docs/en/hooks#limit-http-hooks))

### MCP tool handlers

| Field | Required | Notes |
|---|---|---|
| `server` | yes | Configured server name. **For a server your plugin bundles, use `plugin:<plugin>:<server>`**, e.g. `plugin:my-plugin:db` |
| `tool` | yes | Tool name on that server |
| `input` | no | Tool arguments. String values support `${path}` substitution from the hook input, e.g. `"${tool_input.file_path}"` |
| `onFailure` | no | `"continue"` or `"block"`; on `mcp_tool` requires v2.1.328+ |

- To block an action or add context, the tool must return a single text content item containing only a JSON output object. `isError: true` is a non-blocking error unless the handler sets `onFailure: "block"`. ([hooks#how-the-tools-result-is-read](https://code.claude.com/docs/en/hooks#how-the-tools-result-is-read))
- `mcp_tool` hooks are **skipped** on `SessionStart` at launch (including `--continue`/`--resume`) and on every `Setup`, because MCP servers aren't available yet. They do run on later `SessionStart` events (after `/clear` or compaction). Use a `command` hook for launch-time work. ([hooks#events-that-fire-before-mcp-servers-are-available](https://code.claude.com/docs/en/hooks#events-that-fire-before-mcp-servers-are-available))

Source: [hooks#mcp-tool-hook-fields](https://code.claude.com/docs/en/hooks#mcp-tool-hook-fields).

### Prompt and agent handlers

| Field | Applies to | Required | Default | Notes |
|---|---|---|---|---|
| `prompt` | prompt, agent | yes | - | `$ARGUMENTS` is replaced by the hook input JSON. Without it, the input is appended. `\$` escapes a literal `$` |
| `model` | prompt, agent | no | Model used for background functionality | |
| `timeout` | prompt, agent | no | 30 (prompt), 60 (agent) | |
| `continueOnBlock` | prompt only | no | `false` | `true` feeds an `ok: false` reason back to Claude and continues instead of ending the turn |

The model must answer `{"ok": true|false, "reason": "...", "impossible": true|false}`. `reason` is required when `ok` is `false`. `impossible` is honored only on `Stop`/`SubagentStop` (it lets the turn end). Agent hooks spawn a subagent with tools such as Read, Grep, and Glob, for up to 50 turns, and treat `ok: false` like a prompt hook with `continueOnBlock: true`. ([hooks#prompt-and-agent-hook-fields](https://code.claude.com/docs/en/hooks#prompt-and-agent-hook-fields), [hooks#prompt-hook-configuration](https://code.claude.com/docs/en/hooks#prompt-hook-configuration), [hooks#response-schema](https://code.claude.com/docs/en/hooks#response-schema), [hooks#how-agent-hooks-work](https://code.claude.com/docs/en/hooks#how-agent-hooks-work))

What `ok: false` does depends on the event: on `Stop`/`SubagentStop` Claude keeps working; on `PreToolUse` the call is denied and the turn ends (or, with `continueOnBlock: true`, Claude gets the reason as the tool error); on `PermissionRequest` it does **not** deny; on `PermissionDenied` the output is discarded. See [hooks#response-schema](https://code.claude.com/docs/en/hooks#response-schema) for every event.

---

## Plugin variables in hooks

| Variable | In `command`/`args` | In the hook's environment | Notes |
|---|---|---|---|
| `${CLAUDE_PLUGIN_ROOT}` | yes | yes | Install directory. Changes on every update, so don't write state there |
| `${CLAUDE_PLUGIN_DATA}` | yes | yes | `~/.claude/plugins/data/<id>/`, survives updates. For `node_modules`, venvs, caches |
| `${CLAUDE_PROJECT_DIR}` | yes | yes | Project root where the session started. Stays put when Claude enters a worktree; read `cwd` from the input for the current directory |
| `${user_config.KEY}` | **exec form only** (v2.1.207+) | no | A shell-form hook that references it fails with an error instead of running |
| `CLAUDE_PLUGIN_OPTION_<KEY>` | no | yes, every option, KEY uppercased | Use this from shell-form hooks, e.g. `$CLAUDE_PLUGIN_OPTION_WEBHOOK_URL` |
| `CLAUDE_ENV_FILE` | no | `SessionStart`, `Setup`, `CwdChanged`, `FileChanged` only | Append `export` lines to persist variables for later Bash commands. Not available to hooks running in PowerShell |

- None of these variables are in the environment of commands Claude runs through the Bash tool. ([manifest-reference#where-each-variable-resolves](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves))
- On Windows, substituted paths use forward slashes, except in exec-form hooks and PowerShell hooks (native backslashes). ([components#reference-plugin-paths-and-store-data](https://code.claude.com/docs/en/plugins/components#reference-plugin-paths-and-store-data))
- `$CLAUDE_CODE_REMOTE` is `"true"` in remote web environments and unset in the local CLI. ([hooks#hook-handler-fields](https://code.claude.com/docs/en/hooks#hook-handler-fields))

Sources: [hooks#reference-scripts-by-path](https://code.claude.com/docs/en/hooks#reference-scripts-by-path), [hooks#exec-form-and-shell-form](https://code.claude.com/docs/en/hooks#exec-form-and-shell-form), [manifest-reference#environment-variables](https://code.claude.com/docs/en/plugins/manifest-reference#environment-variables), [manifest-reference#fields-that-run-through-a-shell](https://code.claude.com/docs/en/plugins/manifest-reference#fields-that-run-through-a-shell), [hooks#persist-environment-variables](https://code.claude.com/docs/en/hooks#persist-environment-variables). Canonical variable reference: [plugin-manifest.md](plugin-manifest.md).

---

## Hook events

"Exit 2" is what exit code 2 does on that event. "Types": **all** = `command`, `http`, `mcp_tool`, `prompt`, `agent`; **c/h/m** = `command`, `http`, `mcp_tool`.

| Event | Fires | Matcher filters on (values) | Exit 2 | Types |
|---|---|---|---|---|
| `SessionStart` | Session begins or resumes | `source`: `startup`, `resume`, `clear`, `compact`, `fork` | No (stderr to user) | `command`, `mcp_tool` |
| `Setup` | `--init-only`, or `--init`/`--maintenance` with `-p` | `init`, `maintenance` | No (ignored) | `command` |
| `UserPromptSubmit` | Prompt submitted, before Claude sees it; also scheduled tasks, `/loop`, background subagent reports, cross-session messages | none | Blocks the prompt | all |
| `UserPromptExpansion` | A user-typed command expands into a prompt | `command_name` (e.g. `my-plugin:deploy`) | Blocks the expansion | all |
| `PreSkillShellCommand` (v2.1.332+) | Before a skill's injected `` !`cmd` `` runs | `Bash`, `PowerShell` | Command not run; skill still loads | c/h/m |
| `PreToolUse` | Before a tool call | tool name | Blocks the call | all |
| `PermissionRequest` | Claude Code is about to ask for permission, or would auto-deny a call that can't prompt | tool name | Not a decision | c/h/m, `prompt` |
| `PermissionDenied` | Auto mode denies a tool call | tool name | No (ignored) | all (prompt/agent output discarded) |
| `PostToolUse` | After a tool call succeeds | tool name | Stderr shown to Claude | all |
| `PostToolUseFailure` | After a tool call fails | tool name | Stderr shown to Claude | all |
| `PostToolBatch` | After a batch of parallel tool calls resolves | none | Stops the agentic loop | all |
| `Notification` | Claude Code sends a notification | `notification_type` (`permission_prompt`, `idle_prompt`, `auth_success`, `elicitation_dialog`, `agent_needs_input`, `plugin_notification`, ...) | No (ignored) | c/h/m |
| `MessageDisplay` | While assistant text streams | none | No (original text shown) | c/h/m |
| `SubagentStart` | Subagent spawned or resumed | `agent_type` | No (stderr to user) | c/h/m |
| `SubagentStop` | Subagent finished | `agent_type` | Subagent keeps working | all |
| `TaskCreated` | Task created via `TaskCreate` | none | Rolls back creation | all |
| `TaskCompleted` | Task marked completed | none | Task stays open | all |
| `Stop` | Main agent finished responding (not on user interrupt; see `Interrupt`) | none | Claude keeps working | all |
| `StopFailure` | Turn ends on an API error (instead of `Stop`) | `error` (`rate_limit`, `server_error`, `max_output_tokens`, `unknown`, ...) | No (ignored, except `terminalSequence`) | c/h/m |
| `Interrupt` (v2.1.335+) | An interrupt (such as `Esc`) ends Claude's turn in the main conversation | `source`: `user`, `session`, `system` | No (output and exit code ignored, except `terminalSequence`) | c/h/m |
| `TeammateIdle` | Agent-team teammate about to go idle | none | Teammate keeps working | all |
| `InstructionsLoaded` | A `CLAUDE.md` or `.claude/rules/*.md` file loads | `load_reason` | No | c/h/m |
| `ConfigChange` | A settings, policy, or skill file changes mid-session | `source` (`user_settings`, `project_settings`, `local_settings`, `policy_settings`, `skills`) | Blocks the reload (not `policy_settings`) | c/h/m |
| `CwdChanged` | Working directory changes | none | No (stderr to user) | c/h/m |
| `DirectoryAdded` | Directory added via `/add-dir` or SDK `register_repo_root` | `slash_command`, `register_repo_root` | No (stderr to debug log) | c/h/m |
| `FileChanged` | A watched file changes on disk | literal filenames, e.g. `.envrc\|.env` | No (stderr to user) | c/h/m |
| `WorktreeCreate` | A worktree is created; replaces the default git behavior | none | Any non-zero exit fails creation | c/h/m |
| `WorktreeRemove` | A hook-created worktree is removed | none | Any non-zero exit fails removal if the dir remains | c/h/m |
| `PreCompact` | Before compaction | `manual`, `auto` | Blocks compaction | c/h/m |
| `PostCompact` | After compaction | `manual`, `auto` | No (stderr to user) | c/h/m |
| `PreModelSwitch` (v2.1.251+) | Before a requested model switch | canonical model name, e.g. `claude-opus-5` | Blocks the switch | c/h/m |
| `PostModelSwitch` (v2.1.251+) | After the session's model changes | canonical model name | No (stderr to user) | c/h/m |
| `Elicitation` | An MCP server asks for user input | MCP server name | Declines; no dialog | c/h/m |
| `ElicitationResult` | After the user answers an elicitation | MCP server name | Response becomes decline | c/h/m |
| `SessionEnd` | Session ends | `reason`: `clear`, `resume`, `logout`, `prompt_input_exit`, `other` | No (stderr to user) | c/h/m |

Sources: [hooks#hook-lifecycle](https://code.claude.com/docs/en/hooks#hook-lifecycle), [hooks#matcher-patterns](https://code.claude.com/docs/en/hooks#matcher-patterns), [hooks#exit-code-2-behavior-per-event](https://code.claude.com/docs/en/hooks#exit-code-2-behavior-per-event), [hooks#prompt-based-hooks](https://code.claude.com/docs/en/hooks#prompt-based-hooks). Each event's full input schema and output fields are in its section under [hooks#hook-events](https://code.claude.com/docs/en/hooks#hook-events).

Event notes that matter to plugins:

- **SessionStart**: synchronous SessionStart hooks finish before the first prompt is sent. If a plugin finishes loading after the session starts, the first prompt can reach Claude without that plugin's context, and its `initialUserMessage`/`sessionTitle` are ignored. ([hooks#sessionstart](https://code.claude.com/docs/en/hooks#sessionstart), [hooks#sessionstart-decision-control](https://code.claude.com/docs/en/hooks#sessionstart-decision-control))
- **Setup** doesn't fire on every launch, so don't rely on it to install dependencies. Check on first use and install on miss into `${CLAUDE_PLUGIN_DATA}`. Marketplace-installed plugins get eligible Node.js dependencies installed automatically. ([hooks#setup](https://code.claude.com/docs/en/hooks#setup), [components#install-dependencies-into-the-data-directory](https://code.claude.com/docs/en/plugins/components#install-dependencies-into-the-data-directory))
- **UserPromptExpansion** covers typed `/skill` invocations, which bypass `PreToolUse` on the `Skill` tool. ([hooks#userpromptexpansion](https://code.claude.com/docs/en/hooks#userpromptexpansion))
- **PreSkillShellCommand**: `PreToolUse` doesn't fire for injected commands. To block them, define the hook in settings or a plugin (not in the loading skill's own frontmatter), use matcher `Bash|PowerShell`, a non-async `command`/`http`/`mcp_tool` handler, and `onFailure: "block"`. Older versions warn `Unknown hook event "PreSkillShellCommand" was ignored`. ([hooks#preskillshellcommand](https://code.claude.com/docs/en/hooks#preskillshellcommand))
- **FileChanged**: the matcher also builds the watch list. Each `|` segment is a literal filename in the working directory; regex is useless here. ([hooks#filechanged](https://code.claude.com/docs/en/hooks#filechanged))
- **WorktreeCreate**: a plugin's WorktreeCreate hook doesn't run with `--worktree` plus `--tmux`, because plugins load later. ([hooks#worktreecreate](https://code.claude.com/docs/en/hooks#worktreecreate))
- **SessionEnd**: the 1.5 s budget is raised by per-hook `timeout` values in settings files (up to 60 s), but **timeouts on plugin-provided hooks don't raise it**. Only `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` does. Keep plugin SessionEnd work tiny. ([hooks#sessionend](https://code.claude.com/docs/en/hooks#sessionend))

---

## Input (stdin JSON)

Command hooks read JSON on stdin. HTTP hooks get the same JSON as the POST body. ([hooks#hook-input-and-output](https://code.claude.com/docs/en/hooks#hook-input-and-output))

| Common field | Notes |
|---|---|
| `session_id`, `hook_event_name`, `cwd`, `transcript_path` | Always present. `transcript_path` is written asynchronously and can lag; on `Stop`/`SubagentStop` read `last_assistant_message` instead |
| `prompt_id` | Absent until the first user input |
| `permission_mode` | `"default"`, `"plan"`, `"acceptEdits"`, `"auto"`, `"dontAsk"`, `"bypassPermissions"`. Not sent on every event |
| `effort` | `{ "level": ... }` on tool-context events, for models with effort |
| `scratchpad_dir` | v2.1.257+, when the session has one |
| `agent_id`, `agent_type` | Inside a subagent, or with `--agent` |

Source: [hooks#common-input-fields](https://code.claude.com/docs/en/hooks#common-input-fields).

Frequently used event fields:

| Event | Extra fields |
|---|---|
| `PreToolUse` | `tool_name`, `tool_input`, `tool_use_id`; MCP tools also get `mcp_server` `{name, source}` (v2.1.274+). File-tool `file_path` is always absolute (backslashes on Windows) |
| `PermissionRequest` | `tool_name`, `tool_input` (no `tool_use_id`), optional `permission_suggestions` |
| `PostToolUse` | `tool_input`, `tool_response`, `tool_use_id`, optional `duration_ms` |
| `PostToolUseFailure` | `tool_input`, `tool_use_id`, `error`, optional `is_interrupt` |
| `UserPromptSubmit` | `prompt`, `session_title` |
| `UserPromptExpansion` | `expansion_type`, `command_name`, `command_args`, `command_source`, `prompt` |
| `Stop` / `SubagentStop` | `stop_hook_active`, `last_assistant_message`; Stop also `background_tasks`, `session_crons`; SubagentStop also `agent_id`, `agent_type`, `agent_transcript_path` |
| `SessionStart` | `source`, optional `model`, `agent_type`, `session_title` |
| `SessionEnd` | `reason` |
| `PreCompact` | `trigger`, `custom_instructions` (`null` for auto) |

Sources: [hooks#pretooluse-input](https://code.claude.com/docs/en/hooks#pretooluse-input), [hooks#permissionrequest-input](https://code.claude.com/docs/en/hooks#permissionrequest-input), [hooks#posttooluse-input](https://code.claude.com/docs/en/hooks#posttooluse-input), [hooks#posttoolusefailure-input](https://code.claude.com/docs/en/hooks#posttoolusefailure-input), [hooks#userpromptsubmit-input](https://code.claude.com/docs/en/hooks#userpromptsubmit-input), [hooks#userpromptexpansion-input](https://code.claude.com/docs/en/hooks#userpromptexpansion-input), [hooks#stop-input](https://code.claude.com/docs/en/hooks#stop-input), [hooks#subagentstop-input](https://code.claude.com/docs/en/hooks#subagentstop-input), [hooks#sessionstart-input](https://code.claude.com/docs/en/hooks#sessionstart-input), [hooks#sessionend-input](https://code.claude.com/docs/en/hooks#sessionend-input), [hooks#precompact-input](https://code.claude.com/docs/en/hooks#precompact-input).

Command hooks on macOS/Linux have no controlling terminal and can't open `/dev/tty`. Use `systemMessage` or `terminalSequence` to reach the user. ([hooks#hook-input-and-output](https://code.claude.com/docs/en/hooks#hook-input-and-output))

---

## Output: exit codes

| Exit | Meaning |
|---|---|
| `0` | Success. JSON on stdout is applied. With no JSON there is **no decision**: on `PreToolUse` the normal permission flow applies. Silence doesn't approve |
| `2` | Blocking error on [events that can block](#hook-events). Stderr is the reason, unless the JSON makes a blocking decision with its own reason |
| Other, failure to start, or invalid JSON | Non-blocking error; the action proceeds unless `onFailure: "block"`. A `<hook name> hook failed` notice shows stderr |

| Stdout | Exit 0 | Exit 2 | Other exit code |
|---|---|---|---|
| Valid JSON object | Fields apply | Still blocks; fields are read, but a `PreToolUse` call stays blocked even with `"allow"` | Fields alone decide (counts as failure if `onFailure: "block"`) |
| Unparseable or schema-invalid JSON | Non-blocking error | Blocks; stderr is the reason | Non-blocking error |
| Plain text or nothing | Success | Blocks; stderr is the reason | Non-blocking error |

- **To enforce a policy, exit 2** (or exit 0 with a deny decision). Exit 1 without valid JSON doesn't block. ([hooks#other-exit-codes](https://code.claude.com/docs/en/hooks#other-exit-codes))
- Plain-text stdout on exit 0 reaches Claude's context only on `UserPromptSubmit`, `UserPromptExpansion`, `SessionStart`, and `PostModelSwitch`. On `PreCompact` it becomes compaction instructions. Claude never sees stderr from exit 0. ([hooks#exit-code-0](https://code.claude.com/docs/en/hooks#exit-code-0))
- Stdout counts as JSON only when it is one JSON object with nothing but whitespace around it. Shell-profile `echo` output before it breaks parsing. ([hooks#exit-code-0](https://code.claude.com/docs/en/hooks#exit-code-0), [hooks-guide#shell-profile-output-before-the-json](https://code.claude.com/docs/en/hooks-guide#shell-profile-output-before-the-json))
- With `continue: false` and exit 2, `continue: false` wins on `Stop`/`SubagentStop` (Claude ends its turn). ([hooks#exit-code-2](https://code.claude.com/docs/en/hooks#exit-code-2))
- A blocking error from a plugin hook ends with `This hook comes from the <plugin> plugin.` (v2.1.281+). ([troubleshooting#a-plugin-hook-blocks-a-tool-call-or-prompt](https://code.claude.com/docs/en/plugins/troubleshooting#a-plugin-hook-blocks-a-tool-call-or-prompt))
- If a hook starts a background process, print the decision first and redirect that process's stdout/stderr. Otherwise a sync hook can take up to 10 s to finish, and an `allow` followed by an unredirected child gets the call blocked. ([hooks#hooks-that-start-a-background-process](https://code.claude.com/docs/en/hooks#hooks-that-start-a-background-process))

Source: [hooks#exit-code-output](https://code.claude.com/docs/en/hooks#exit-code-output).

### Timeouts

A timed-out `command`/`http`/`mcp_tool` hook is canceled and its output discarded, so it makes no decision. On `PreToolUse` the call **continues** through the normal permission flow, so a stalled hook is not a gate. On `PreModelSwitch` a timeout blocks the switch. On `UserPromptSubmit`, a timeout discards `additionalContext` and the prompt still goes through. ([hooks#timeouts](https://code.claude.com/docs/en/hooks#timeouts), [hooks#userpromptsubmit](https://code.claude.com/docs/en/hooks#userpromptsubmit))

### Block when a hook fails

Set `"onFailure": "block"` on a `command`, `http` (v2.1.295+), or `mcp_tool` (v2.1.328+) hook to make a failure act like exit 2 for that event (on `PermissionRequest` it denies). Failures include: can't start, exit code other than 0 or 2 (even with allow JSON), HTTP non-2xx or connection failure, MCP server not connected or tool error, timeout, and invalid JSON output. Plain-text stdout is not a failure. `onFailure` has no effect on `Stop`, `SubagentStop`, `TaskCompleted`, `TeammateIdle`, or `async`/`asyncRewake` hooks. ([hooks#block-the-action-when-a-hook-fails](https://code.claude.com/docs/en/hooks#block-the-action-when-a-hook-fails))

On Windows without Git Bash, a shell-form `PreToolUse`, `PermissionRequest`, or `PreSkillShellCommand` command hook with `onFailure` unset can block on failure. ([hooks#failed-hooks-on-windows-without-git-bash](https://code.claude.com/docs/en/hooks#failed-hooks-on-windows-without-git-bash))

---

## Output: JSON

Exit 0 and print one JSON object. Three kinds of fields: universal fields, top-level `decision`/`reason`, and `hookSpecificOutput` (which needs `hookEventName`). ([hooks#json-output](https://code.claude.com/docs/en/hooks#json-output))

| Universal field | Default | Effect |
|---|---|---|
| `continue` | `true` | `false` stops Claude entirely. It does **not** block a `PreToolUse` call; also return `permissionDecision: "deny"` for that |
| `stopReason` | - | Shown to the user when `continue` is `false`; stays in the conversation |
| `systemMessage` | - | Warning shown to the user (some events discard it) |
| `suppressOutput` | `false` | Has no effect |
| `terminalSequence` | - | Allowlisted escape sequence (OSC `0`/`1`/`2`/`9`/`99`/`777`, BEL) that Claude Code emits for you; interactive sessions only, not from async hooks |

- `additionalContext`, `systemMessage`, `initialUserMessage`, and plain stdout are each capped at 10,000 characters. Longer output is saved to a file and Claude gets the path plus a 2,000-character preview. The cap can't be raised. ([hooks#json-output](https://code.claude.com/docs/en/hooks#json-output))
- A field at the wrong level (for example a top-level `permissionDecision`) is silently ignored. The debug log shows `Hook JSON output had unrecognized keys`. ([hooks-guide#fields-at-the-wrong-level](https://code.claude.com/docs/en/hooks-guide#fields-at-the-wrong-level))
- Write `additionalContext` as factual statements ("This repo uses `bun test`"), not imperative system commands, which can trigger prompt-injection defenses. For static rules, prefer CLAUDE.md. ([hooks#add-context-for-claude](https://code.claude.com/docs/en/hooks#add-context-for-claude))

### Decision control by event

| Events | Pattern | Key fields |
|---|---|---|
| `UserPromptSubmit`, `UserPromptExpansion`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`, `Stop`, `SubagentStop`, `ConfigChange`, `PreCompact` | Top-level `decision` | `decision: "block"` (the only value), `reason` |
| `TeammateIdle`, `TaskCompleted`, `TaskCreated` | Exit code or top-level `decision` | Exit 2 or `decision: "block"` |
| `PreToolUse` | `hookSpecificOutput` | `permissionDecision` (`allow`/`deny`/`ask`/`defer`), `permissionDecisionReason`, `updatedInput`, `additionalContext` |
| `PreModelSwitch` | `hookSpecificOutput` or `decision` | `permissionDecision` (`allow`/`deny`/`ask`) |
| `PreSkillShellCommand` | `hookSpecificOutput` or `decision` | PreToolUse format; can only block |
| `PermissionRequest` | `hookSpecificOutput` | `decision.behavior` (`allow`/`deny`) |
| `PermissionDenied` | `hookSpecificOutput` | `retry: true` |
| `WorktreeCreate` | Path return | Command: path on stdout; HTTP: `hookSpecificOutput.worktreePath` |
| `WorktreeRemove` | Exit code | JSON discarded |
| `Elicitation`, `ElicitationResult` | `hookSpecificOutput` or `decision` | `action` (`accept`/`decline`/`cancel`), `content` |
| `MessageDisplay` | `hookSpecificOutput` | `displayContent` (display only) |
| `SessionStart`, `SubagentStart`, `PostModelSwitch` | Context only | `additionalContext`; SessionStart also `initialUserMessage`, `sessionTitle`, `watchPaths`, `reloadSkills` |
| `Setup`, `Notification`, `SessionEnd`, `PostCompact`, `InstructionsLoaded`, `StopFailure`, `CwdChanged`, `DirectoryAdded`, `FileChanged` | None | Side effects only |

Source: [hooks#decision-control](https://code.claude.com/docs/en/hooks#decision-control).

---

## PreToolUse decision control

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "deny",
    "permissionDecisionReason": "Destructive command blocked by hook"
  }
}
```

| Field | Values / behavior |
|---|---|
| `permissionDecision` | `"allow"`: skips the permission prompt. Deny and ask rules are still evaluated, and some prompts can't be skipped (actions no mode auto-approves, reads from network paths, Agent SDK `always_ask` tools). `AskUserQuestion` and `ExitPlanMode` need `"allow"` **with** `updatedInput`. Plan mode limits hook approvals of edits |
| | `"deny"`: prevents the call. Holds in every permission mode, including `bypassPermissions` |
| | `"ask"`: shows the permission prompt. A plugin hook's prompt is labeled `[plugin:<name>]` |
| | `"defer"`: ends the turn so the call can be resumed later; `-p` only. See [Defer a tool call](#defer-a-tool-call--p-only) |
| `permissionDecisionReason` | `"deny"`: shown to Claude. `"ask"`: shown to the user in the prompt (in a `-p` run where nobody can answer, Claude reads it in the tool result). **`"allow"` and `"defer"`: written to the debug log only** |
| `updatedInput` | Replaces the **entire** tool input, so include unchanged fields. Permission rules are evaluated against the returned input. With `"allow"` it auto-approves; with `"ask"` the user sees the modified input; **ignored for `"defer"`**. Without a `permissionDecision` in auto mode, the changed call can be denied |
| `additionalContext` | Added next to the tool result |

In Claude Code v2.1.345 and later, auto mode ignores `allow` from a `PreToolUse` or `PermissionRequest` hook defined in a skill, command, or subagent. `deny` still works. `AskUserQuestion` and `ExitPlanMode` still accept `allow` with `updatedInput`.

- Several PreToolUse hooks: precedence is **`deny` > `defer` > `ask` > `allow`**. If more than one returns `updatedInput`, they aren't merged and there's no guarantee which wins. ([hooks-guide#combine-results-from-multiple-hooks](https://code.claude.com/docs/en/hooks-guide#combine-results-from-multiple-hooks), [hooks-guide#limitations](https://code.claude.com/docs/en/hooks-guide#limitations))
- Exit 2 routes like `"deny"`, with stderr as the reason.
- The top-level `decision`/`reason` fields are deprecated for PreToolUse. `"approve"` maps to `"allow"` and `"block"` to `"deny"`.
- Hooks can't loosen restrictions beyond permission rules, and PreToolUse fires before any permission-mode check. ([hooks-guide#hooks-and-permission-modes](https://code.claude.com/docs/en/hooks-guide#hooks-and-permission-modes))

Sources: [hooks#pretooluse-decision-control](https://code.claude.com/docs/en/hooks#pretooluse-decision-control), [hooks#tools-that-require-user-interaction](https://code.claude.com/docs/en/hooks#tools-that-require-user-interaction), [hooks#pretooluse-updatedinput-in-auto-mode](https://code.claude.com/docs/en/hooks#pretooluse-updatedinput-in-auto-mode).

### Defer a tool call (`-p` only)

`"defer"` is for integrations that run `claude -p` as a subprocess and read its JSON output, such as an Agent SDK app or a custom UI. It pauses Claude at a tool call so the caller can collect input and resume. ([hooks#defer-a-tool-call-for-later](https://code.claude.com/docs/en/hooks#defer-a-tool-call-for-later))

Constraints:

- Honored **only in non-interactive mode (`-p`)**, and **only when Claude makes a single tool call in the turn**.
- In an interactive session, Claude Code logs a warning and ignores the hook result.
- If Claude makes several tool calls at once, `"defer"` is ignored with a warning and the tool goes through the normal permission flow.

Round trip (typical case: `AskUserQuestion`, which a `-p` run offers only when it has a permission host such as `--permission-prompt-tool`):

1. Claude calls the tool; `PreToolUse` fires.
2. The hook returns `permissionDecision: "defer"`. The tool doesn't run. The turn ends with a result whose `stop_reason` is `"tool_deferred"`, and the pending call stays in the transcript.
3. The caller reads `deferred_tool_use` (`id`, `name`, `input`) from the result and collects the answer.
4. The caller runs `claude -p --resume <session-id>` with the same permission host. The same call fires `PreToolUse` again.
5. The hook returns `"allow"` with the answer in `updatedInput`, and the tool runs.

```json
{
  "type": "result",
  "subtype": "success",
  "stop_reason": "tool_deferred",
  "session_id": "abc123",
  "deferred_tool_use": {
    "id": "toolu_01abc",
    "name": "AskUserQuestion",
    "input": { "questions": [] }
  }
}
```

- **No timeout or retry limit.** The session stays on disk until the `cleanupPeriodDays` retention sweep deletes it, after **30 days by default**. ([settings-reference#cleanupperioddays](https://code.claude.com/docs/en/settings-reference#cleanupperioddays))
- The hook may return `"defer"` again. If you sent a prompt with that resume, Claude answers it without the tool result and doesn't run the call, so resume **without a prompt** until the hook returns `"allow"` or `"deny"`. `-p` accepts no prompt when resuming a deferred call. ([hooks#setup](https://code.claude.com/docs/en/hooks#setup))
- Resuming with `-p` doesn't restore a stored permission mode; pass `--permission-mode` or `--dangerously-skip-permissions` again. To resume in plan mode, pass `--permission-prompt-tool` with `--resume` (v2.1.246+).
- **`stop_reason: "tool_deferred_unavailable"`**: the deferred tool isn't available in the resumed session (for example, its MCP server isn't connected). `PreToolUse` doesn't fire, prompts don't reach Claude, and the run exits with code 1. Make the tool available and resume, or drop the call by resuming with a prompt and `CLAUDE_CODE_DROP_UNAVAILABLE_DEFERRED_TOOL=1` (behavior from v2.1.319). ([hooks#resume-when-a-deferred-tool-is-unavailable](https://code.claude.com/docs/en/hooks#resume-when-a-deferred-tool-is-unavailable))
- `"defer"` is not a `PreModelSwitch` value, and on `PreSkillShellCommand` it blocks the command like `"deny"`. ([hooks#premodelswitch-decision-control](https://code.claude.com/docs/en/hooks#premodelswitch-decision-control), [hooks#preskillshellcommand-decision-control](https://code.claude.com/docs/en/hooks#preskillshellcommand-decision-control))

---

## Other events' decision fields

**PermissionRequest** ([hooks#permissionrequest-decision-control](https://code.claude.com/docs/en/hooks#permissionrequest-decision-control), [hooks#permission-update-entries](https://code.claude.com/docs/en/hooks#permission-update-entries))

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PermissionRequest",
    "decision": {
      "behavior": "allow",
      "updatedInput": { "command": "npm run lint" }
    }
  }
}
```

- `behavior`: `"allow"` or `"deny"`. Exit 2 is **not** a decision here; return the object.
- `updatedInput` (allow only): replaces the entire input and is re-checked against deny and ask rules. Never return `{}`, which would wipe the input.
- `updatedPermissions` (allow only): permission update entries (`addRules`, `replaceRules`, `removeRules`, `setMode`, `addDirectories`, `removeDirectories`), each with a `destination` of `session`, `localSettings`, `projectSettings`, or `userSettings`.
- `message` (deny only) tells Claude why. `interrupt: true` (deny only) stops Claude.

**PostToolUse** ([hooks#posttooluse-decision-control](https://code.claude.com/docs/en/hooks#posttooluse-decision-control))

- `decision: "block"` adds `reason` next to the tool result. The tool already ran, and Claude still sees the original output.
- `updatedToolOutput` replaces what Claude sees and must match the tool's output shape. `updatedMCPToolOutput` is the MCP-only variant.
- `additionalContext`; `classifierContext` (v2.1.236+) is a note for the auto mode classifier, not for Claude.

**UserPromptSubmit** ([hooks#userpromptsubmit-decision-control](https://code.claude.com/docs/en/hooks#userpromptsubmit-decision-control))

- `decision: "block"` rejects the prompt; `reason` is shown to the user and not added to context. The block message ends with `Original prompt:` unless `hookSpecificOutput.suppressOriginalPrompt` is `true`.
- `hookSpecificOutput.additionalContext` and `hookSpecificOutput.sessionTitle`. Plain stdout also becomes context.

**Stop / SubagentStop** ([hooks#stop-decision-control](https://code.claude.com/docs/en/hooks#stop-decision-control), [hooks#stop-input](https://code.claude.com/docs/en/hooks#stop-input))

- `decision: "block"` plus a required `reason` keeps Claude working. Or return `hookSpecificOutput.additionalContext` for non-error feedback (shown as `Stop hook says: ...`).
- Check `stop_hook_active` and exit early when it's `true`. Claude Code overrides the block after 8 consecutive continuations (`CLAUDE_CODE_STOP_HOOK_BLOCK_CAP` raises the cap).

**SessionStart** ([hooks#sessionstart-decision-control](https://code.claude.com/docs/en/hooks#sessionstart-decision-control))

- `additionalContext` (or plain stdout) is added to Claude's context. **Plain stdout is not shown to the user**; use `systemMessage` for a visible notice.
- `initialUserMessage` (`-p` only), `sessionTitle` (for `startup`/`resume`/`fork`), `watchPaths` (absolute paths for `FileChanged`), `reloadSkills: true` (re-scan skills a hook installed).

**PreCompact**: exit 2 or `decision: "block"` blocks compaction; stdout on exit 0 becomes instructions for the compaction summary. ([hooks#precompact](https://code.claude.com/docs/en/hooks#precompact), [hooks#precompact-output](https://code.claude.com/docs/en/hooks#precompact-output))

---

## Async hooks

`"async": true` (command hooks only) runs the hook in the background. It can't block: `decision`, `permissionDecision`, and `continue` have no effect. When it exits, its `additionalContext` and `systemMessage` are delivered to Claude on the next turn (not shown to you). `timeout` isn't enforced once it's running (it is for `asyncRewake`). In `-p` runs, async hooks still running at teardown are killed. Print the JSON alone on stdout, or on a line of its own. ([hooks#run-hooks-in-the-background](https://code.claude.com/docs/en/hooks#run-hooks-in-the-background), [hooks#how-async-hooks-execute](https://code.claude.com/docs/en/hooks#how-async-hooks-execute))

---

## Patterns for plugins

### Format after edits (non-blocking)

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          { "type": "command", "command": "\"${CLAUDE_PLUGIN_ROOT}/scripts/format.sh\"", "timeout": 30 }
        ]
      }
    ]
  }
}
```

A PostToolUse hook that exits 0 shows nothing in the transcript. Confirm it ran through the debug log or by its effect. ([components#hooks](https://code.claude.com/docs/en/plugins/components#hooks))

### Guard a tool call (blocking)

```bash
#!/bin/bash
# scripts/block-rm.sh: PreToolUse hook on Bash
input=$(cat)
command=$(jq -er '.tool_input.command // ""' <<<"$input") || { echo "Blocked: can't read hook input" >&2; exit 2; }

# The `if` filter checks every subcommand, so `npm test && rm -rf x` reaches
# this script too: look for rm as a word anywhere, not only at the start.
re='(^|[;&|(`[:space:]])rm([[:space:]]|$)'
if [[ $command =~ $re ]]; then
  echo "Blocked: rm commands are not allowed" >&2
  exit 2   # blocks the call; stderr goes to Claude
fi
exit 0     # no decision: normal permission flow applies
```

Adapted from [hooks#exit-code-2](https://code.claude.com/docs/en/hooks#exit-code-2). For a policy hook, add `"onFailure": "block"` so a missing script or crash doesn't let everything through. Bash matching in hooks is best-effort; for a hard ban, a `Bash(rm *)` deny rule in permission settings is the documented tool ([hooks#how-if-patterns-match-bash-commands](https://code.claude.com/docs/en/hooks#how-if-patterns-match-bash-commands)).

### Install dependencies into the data directory

From [components#install-dependencies-into-the-data-directory](https://code.claude.com/docs/en/plugins/components#install-dependencies-into-the-data-directory): reinstall only when `package.json` changed.

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "diff -q \"${CLAUDE_PLUGIN_ROOT}/package.json\" \"${CLAUDE_PLUGIN_DATA}/package.json\" >/dev/null 2>&1 || (cd \"${CLAUDE_PLUGIN_DATA}\" && cp \"${CLAUDE_PLUGIN_ROOT}/package.json\" . && npm install) || rm -f \"${CLAUDE_PLUGIN_DATA}/package.json\""
          }
        ]
      }
    ]
  }
}
```

### Add session context

```bash
#!/bin/bash
# SessionStart: plain stdout becomes context for Claude (not shown to the user)
echo "Current branch: $(git -C "$CLAUDE_PROJECT_DIR" branch --show-current 2>/dev/null)"
```

To show a visible notice instead, print `{"systemMessage": "..."}`. ([hooks#sessionstart-decision-control](https://code.claude.com/docs/en/hooks#sessionstart-decision-control), [hooks#json-output](https://code.claude.com/docs/en/hooks#json-output))

---

## Plugin-specific gotchas

| Mistake | Fix | Source |
|---|---|---|
| `hooks/hooks.json` without the top-level `"hooks"` wrapper | Wrap the event map; only inline manifest objects omit it | [manifest-reference#hooks](https://code.claude.com/docs/en/plugins/manifest-reference#hooks) |
| Unquoted `${CLAUDE_PLUGIN_ROOT}` in shell form (breaks on paths with spaces) | `"\"${CLAUDE_PLUGIN_ROOT}/scripts/x.sh\""`, or exec form with `args` | [manifest-reference#quoting-and-path-separators](https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators) |
| `${user_config.KEY}` in a shell-form hook | Exec form (`args`), or read `$CLAUDE_PLUGIN_OPTION_<KEY>` | [hooks#exec-form-and-shell-form](https://code.claude.com/docs/en/hooks#exec-form-and-shell-form) |
| Writing state under `${CLAUDE_PLUGIN_ROOT}` | Use `${CLAUDE_PLUGIN_DATA}`; the root changes on update | [components#reference-plugin-paths-and-store-data](https://code.claude.com/docs/en/plugins/components#reference-plugin-paths-and-store-data) |
| `hooks:` in a plugin agent's frontmatter | Ignored; move to `hooks/hooks.json` | [components#frontmatter-fields-in-plugin-agents](https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents) |
| Matching the plugin's MCP tools by bare server name | `mcp__plugin_<plugin>_<server>__.*`; `mcp_tool` `server` is `plugin:<plugin>:<server>` | [hooks#match-mcp-tools](https://code.claude.com/docs/en/hooks#match-mcp-tools) |
| Matching a plugin subagent as `reviewer` | `^my-plugin:reviewer$` | [hooks#subagentstart](https://code.claude.com/docs/en/hooks#subagentstart) |
| `if` on a non-tool event | The handler never runs; remove `if` or filter in the script | [hooks#common-fields](https://code.claude.com/docs/en/hooks#common-fields) |
| `Task` as the subagent tool matcher | The tool is `Agent` | [hooks#pretooluse](https://code.claude.com/docs/en/hooks#pretooluse) |
| Exit 1 to block | Exit 2, or exit 0 with a deny decision | [hooks#other-exit-codes](https://code.claude.com/docs/en/hooks#other-exit-codes) |
| `timeout` in milliseconds | `timeout` is in seconds; command hooks already default to 600 | [hooks#common-fields](https://code.claude.com/docs/en/hooks#common-fields) |
| Expecting SessionStart stdout to greet the user | Stdout goes to Claude; use `systemMessage` | [hooks#exit-code-0](https://code.claude.com/docs/en/hooks#exit-code-0) |
| `suppressOutput` to hide output | Has no effect | [hooks#json-output](https://code.claude.com/docs/en/hooks#json-output) |
| Long SessionEnd work in a plugin | Plugin timeouts don't raise the 1.5 s budget | [hooks#sessionend](https://code.claude.com/docs/en/hooks#sessionend) |
| `mcp_tool` hook for launch-time setup | Skipped at launch; use a `command` hook | [hooks#events-that-fire-before-mcp-servers-are-available](https://code.claude.com/docs/en/hooks#events-that-fire-before-mcp-servers-are-available) |
| Same handler in plugin and user settings | Runs twice; plugin copies aren't deduplicated | [hooks#hook-handler-fields](https://code.claude.com/docs/en/hooks#hook-handler-fields) |
| Script not executable | `chmod +x scripts/*.sh` | [hooks-guide#hook-error-in-output](https://code.claude.com/docs/en/hooks-guide#hook-error-in-output) |

---

## Validate and debug

1. **Validate**: `claude plugin validate <plugin-dir>` catches JSON syntax errors in `hooks/hooks.json` and warns about unquoted path variables in shell-form hooks. ([troubleshooting#hooks-fail-to-load](https://code.claude.com/docs/en/plugins/troubleshooting#hooks-fail-to-load), [manifest-reference#quoting-and-path-separators](https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators))
2. **Reload**: after editing, run `/reload-plugins`. The summary line includes a hook count, and load failures show in the `/plugin` **Errors** tab (`Couldn't load hooks from <path>`, `hooks path not found: <path>`, `hooks path escapes plugin directory: <path>`). ([cli-reference#reload-summary](https://code.claude.com/docs/en/plugins/cli-reference#reload-summary), [troubleshooting#hooks-fail-to-load](https://code.claude.com/docs/en/plugins/troubleshooting#hooks-fail-to-load))
3. **Inspect**: `/hooks` opens a read-only list of registered hooks, labeled by source (including the plugin). ([hooks#the-hooks-menu](https://code.claude.com/docs/en/hooks#the-hooks-menu))
4. **Test the script alone**: `echo '{"tool_name":"Bash","tool_input":{"command":"ls"}}' | ./scripts/my-hook.sh; echo $?`. ([hooks-guide#hook-error-in-output](https://code.claude.com/docs/en/hooks-guide#hook-error-in-output))
5. **Debug log**: `claude --debug-file <path>`, or `claude --debug` (writes `~/.claude/debug/<session-id>.txt` and doesn't print to the terminal), or `/debug` mid-session. In v2.1.296+, search for `Hooks:` lines with durations. Set `CLAUDE_CODE_DEBUG_LOG_LEVEL=verbose` for matcher details. ([hooks#debug-hooks](https://code.claude.com/docs/en/hooks#debug-hooks))
6. **Transcript**: `Ctrl+O` shows `systemMessage` text, blocking messages, and `hook failed` notices. ([hooks-guide#check-what-a-hook-did](https://code.claude.com/docs/en/hooks-guide#check-what-a-hook-did))
7. **Plugin directory gone** (`Failed to run: Plugin directory does not exist`): run `/reload-plugins` (or `/reload-plugins --force`). ([troubleshooting#plugin-directory-does-not-exist](https://code.claude.com/docs/en/plugins/troubleshooting#plugin-directory-does-not-exist))

---

## Security

- Command hooks run with the user's full permissions. Review every command you ship. ([hooks#disclaimer](https://code.claude.com/docs/en/hooks#disclaimer))
- Validate input, quote shell variables (`"$VAR"`), reject `..` in paths, use absolute paths via placeholders, and skip `.env`, `.git/`, and keys. ([hooks#security-best-practices](https://code.claude.com/docs/en/hooks#security-best-practices))
- `if` filtering is best-effort. Use permission rules for hard allow or deny. ([hooks#how-if-patterns-match-bash-commands](https://code.claude.com/docs/en/hooks#how-if-patterns-match-bash-commands))
- For an MCP tool call, base trust decisions on `mcp_server.source`, not on the server name or the tool-name prefix. ([hooks#pretooluse-input](https://code.claude.com/docs/en/hooks#pretooluse-input))

---

## Sources

- [Hooks reference](https://code.claude.com/docs/en/hooks)
- [Automate actions with hooks (guide)](https://code.claude.com/docs/en/hooks-guide)
- [Add components to a plugin: Hooks](https://code.claude.com/docs/en/plugins/components#hooks)
- [Plugin manifest reference: hooks, environment variables, quoting](https://code.claude.com/docs/en/plugins/manifest-reference#hooks)
- [Plugin loading: hooks when two plugins share a name](https://code.claude.com/docs/en/plugins/loading#hooks-when-two-enabled-plugins-share-a-name)
- [Troubleshoot plugins: hooks](https://code.claude.com/docs/en/plugins/troubleshooting#couldnt-load-hooks-from-and-hooks-that-dont-fire)
- [Plugin commands reference: /reload-plugins](https://code.claude.com/docs/en/plugins/cli-reference#reload-plugins)
- [React to events with a mod](https://code.claude.com/docs/en/plugins/mods/events)
- [Settings reference: cleanupPeriodDays](https://code.claude.com/docs/en/settings-reference#cleanupperioddays)
