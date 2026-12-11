# Other Plugin Components

The plugin components besides skills, commands, agents, and settings hooks: MCP servers, LSP servers, output styles, themes, monitors, executables (`bin/`), channels, workflows, and mods.

Other schema files cover the rest:

- `plugin.json` fields, path rules, `userConfig`, and the full path-variable table: [plugin-manifest.md](./plugin-manifest.md)
- `hooks/hooks.json`, hook events, and `mcp_tool` hooks: [hooks-schema.md](./hooks-schema.md)
- Skill, command, and agent frontmatter: [skill-agent-frontmatter.md](./skill-agent-frontmatter.md)
- Installing, caching, and Node.js dependency installs: [../best-practices/distribution.md](../best-practices/distribution.md)

After adding a component, run `claude plugin validate .` from the plugin directory, then `/reload-plugins` in a running session (or start a new one) ([components](https://code.claude.com/docs/en/plugins/components#add-components-to-a-plugin)).

## At a glance

| Component | Default location | Manifest key | Key vs default | Notes |
| :- | :- | :- | :- | :- |
| MCP servers | `.mcp.json` | `mcpServers` | Merges (default file loads first) | Also accepts `.mcpb`/`.dxt` bundles |
| LSP servers | `.lsp.json` | `lspServers` | Merges (default file loads first) | Strict objects. `claude plugin validate` doesn't check `.lsp.json` |
| Output styles | `output-styles/<name>.md` | `outputStyles` | Replaces | Shown as `<plugin>:<name>` |
| Themes | `themes/<slug>.json` | `experimental.themes` | Replaces | Top-level `themes` still loads, with a validate warning |
| Monitors | `monitors/monitors.json` | `experimental.monitors` | Replaces | Top-level `monitors` still loads, with a validate warning. Not started with `-p` |
| Executables | `bin/` | none | n/a | On the Bash tool's `PATH` while the plugin is enabled |
| Workflows | `workflows/*.js` | `workflows` | Replaces | Runs as `/<plugin>:<name>` |
| Channels | none | `channels` | n/a | Binds to one of the plugin's MCP servers |
| Mods | `hooks/hooks.json` `modules` key | `types` (declarations only) | n/a | JavaScript/TypeScript hooks module. v2.1.287+ |

"Replaces" means that setting the key stops the default folder scan. To keep the folder, list it in the key too, and `claude plugin list` warns `Default <folder>/ folder is ignored because the manifest sets "<key>"` when you don't. "Merges" means the default file and the manifest both load, and when a server name appears in both, the one declared later (the manifest's) wins. Every manifest path must start with `./`, exist, and stay inside the plugin root ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location), [path rules](https://code.claude.com/docs/en/plugins/manifest-reference#path-rules), [standard layout](https://code.claude.com/docs/en/plugins/manifest-reference#standard-layout)).

`lspServers` configs, `monitors` entries, `channels` entries, and `userConfig` options are strict objects. An unknown key inside one stops the whole plugin from loading. Unknown top-level manifest keys are only stripped, with a validate warning ([unrecognized fields](https://code.claude.com/docs/en/plugins/manifest-reference#unrecognized-fields)).

---

## MCP servers

An MCP server gives Claude tools from an external system. When the plugin is enabled, its servers start automatically at session startup. Users add and remove plugin servers by installing or uninstalling the plugin, not through `/mcp`, but they can switch one off in `/mcp` ([mcp](https://code.claude.com/docs/en/mcp#plugin-provided-mcp-servers)).

### Where to declare them

**`.mcp.json` at the plugin root** (default). It has the same shape as a project `.mcp.json`, and you can leave out the `mcpServers` wrapper ([components](https://code.claude.com/docs/en/plugins/components#mcp-servers)):

```json
{
  "mcpServers": {
    "db": {
      "command": "node",
      "args": ["${CLAUDE_PLUGIN_ROOT}/server.js"],
      "env": { "DATA_DIR": "${CLAUDE_PLUGIN_DATA}" }
    }
  }
}
```

**`mcpServers` in `plugin.json`** takes any of these shapes, or an array that mixes them ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#mcpservers)):

| Shape | Example | Behavior |
| :- | :- | :- |
| `.json` file path | `"./mcp/servers.json"` | File read as an `mcpServers` map |
| MCPB bundle path | `"./servers/db.mcpb"` | `.mcpb` or `.dxt` bundle extracted into `mcpb/` under the plugins root |
| MCPB bundle URL | `"https://example.com/server.mcpb"` | Downloaded, then extracted the same way |
| Inline map | `{ "api": { "command": "node", "args": ["${CLAUDE_PLUGIN_ROOT}/api.js"] } }` | Server configs keyed by name |

Load order: `.mcp.json` first, then each `mcpServers` shape in order. A server name declared later replaces an earlier one. A bundle path or URL must end in `.mcpb` or `.dxt`. A file path that is absolute or contains `..` produces a `path not read` message ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#containment-and-existence)).

### Server entry fields

| Field | Applies to | Type | Notes |
| :- | :- | :- | :- |
| `type` | all | `"stdio"`, `"http"`, `"sse"`, `"ws"` | An entry with no `type` is read as stdio, so a `url` entry without `type` fails ([mcp](https://code.claude.com/docs/en/mcp#add-a-server-from-an-mcpservers-json-block)) |
| `command` | stdio | string | Executable to start |
| `args` | stdio | array of strings | Each element is one argument, so no quoting is needed ([components](https://code.claude.com/docs/en/plugins/components#server-names-tool-names-and-reloads)) |
| `env` | stdio | object of strings | Environment for the server process |
| `url` | http, sse, ws | string | Must be a valid absolute URL. An empty `url` shows the server as `not configured`, with no error, so a plugin can ship a placeholder ([mcp](https://code.claude.com/docs/en/mcp#connection-failures-and-unconfigured-servers)) |
| `headers` | http, sse, ws | object of strings | Static request headers |
| `headersHelper` | http, sse, ws | string (shell command) | Prints a JSON object of headers to stdout, with a 10 s limit. Overrides same-named static headers ([mcp](https://code.claude.com/docs/en/mcp#use-dynamic-headers-for-custom-authentication)) |
| `timeout` | all | number (ms, at least 1000) | Caps each tool call and overrides `MCP_TOOL_TIMEOUT` ([mcp](https://code.claude.com/docs/en/mcp#time-limits-on-mcp-tool-calls)) |
| `alwaysLoad` | all | boolean | `true` loads the tools upfront (not deferred behind tool search), and startup waits up to 5 s for them. `false` (v2.1.287+) keeps every tool deferred ([mcp](https://code.claude.com/docs/en/mcp#exempt-a-server-from-deferral), [mcp](https://code.claude.com/docs/en/mcp#defer-a-servers-tools)) |

WebSocket (`ws`) servers accept the same `url`, `headers`, `headersHelper`, `timeout`, and `alwaysLoad` fields as `http`, and authenticate with headers only ([mcp](https://code.claude.com/docs/en/mcp#option-4-add-a-remote-websocket-server)). For OAuth on remote servers, see [Authenticate with remote MCP servers](https://code.claude.com/docs/en/mcp#authenticate-with-remote-mcp-servers).

Server names (the keys) use letters, numbers, hyphens, and underscores. Claude Code skips the reserved names `workspace`, `claude-in-chrome`, `computer-use`, `Claude Preview`, and `Claude Browser` and shows a warning ([mcp](https://code.claude.com/docs/en/mcp#configuration-warnings)).

### Variables in MCP configs

| Server type | Where `${...}` resolves | Exported to the process |
| :- | :- | :- |
| stdio | `command`, `args`, `env` | `CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, `CLAUDE_PROJECT_DIR` |
| http, sse, ws | `url`, `headers`, `headersHelper` | n/a |

Source: [manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves). For what each variable means, see [plugin-manifest.md](./plugin-manifest.md).

- `${CLAUDE_PLUGIN_ROOT}` changes on every update. Keep state, `node_modules`, and caches in `${CLAUDE_PLUGIN_DATA}` ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#environment-variables)). A plugin config can use `${CLAUDE_PROJECT_DIR}` directly, without the `:-default` that project configs need ([mcp](https://code.claude.com/docs/en/mcp#option-3-add-a-local-stdio-server)).
- `${VAR}` and `${VAR:-default}` read the user's environment ([mcp](https://code.claude.com/docs/en/mcp#environment-variable-expansion-in-mcpjson)). Give each one a default or document it. The docs disagree about what an unset `${VAR}` does to a plugin server (see the note below).
- In a remote server's `url` and `headers`, credential variables such as `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN`, `AWS_BEARER_TOKEN_BEDROCK`, `HTTPS_PROXY`, and `NPM_TOKEN` always read as empty, and their `:-default` is ignored. Have users copy the value into a variable with a name of your own ([mcp](https://code.claude.com/docs/en/mcp#credential-variables-that-read-as-empty)).
- `${user_config.KEY}` substitutes in MCP config, for example in `env`, `headers`, or `url` ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#reference-a-saved-value)). It is **rejected in `headersHelper`**: since v2.1.207 the server is reported as misconfigured. Put the value in `headers` instead ([mcp](https://code.claude.com/docs/en/mcp#use-dynamic-headers-for-custom-authentication)). MCP processes don't receive `CLAUDE_PLUGIN_OPTION_<KEY>`. Only hook processes do.

> Unset variables: [mcp](https://code.claude.com/docs/en/mcp#unset-variables-without-a-default) says the config still loads with the literal `${VAR}` text and a warning. [troubleshooting](https://code.claude.com/docs/en/plugins/troubleshooting#invalid-mcp-server-config-for-and-mcp-servers-that-dont-start) lists `Missing environment variables: <names>` as an `Invalid MCP server config` error. Don't rely on either behavior.

`headersHelper` from a plugin:
- Runs in the plugin's root directory ([mcp](https://code.claude.com/docs/en/mcp#where-the-helper-runs)).
- Receives `CLAUDE_CODE_MCP_SERVER_NAME`, `CLAUDE_CODE_MCP_SERVER_URL`, and `CLAUDE_PLUGIN_ROOT`, but no option values.
- Runs with credential-looking variables removed: any name containing `TOKEN`, `SECRET`, `PASSWORD`, `KEY`, or `AUTH`, in either case ([mcp](https://code.claude.com/docs/en/mcp#which-variables-a-helper-can-read)). The helper has to read its credential from a file or a credential store.

### Names users and configs see

| What | Form | Example (`db` server in `my-plugin`) |
| :- | :- | :- |
| Server name in `/mcp` and in an `mcp_tool` hook's `server` field | `plugin:<plugin>:<server>` | `plugin:my-plugin:db` |
| Tool name in permission rules, `allowed-tools`, agent `tools`, and hook matchers | `mcp__plugin_<plugin>_<server>__<tool>` | `mcp__plugin_my-plugin_db__query` |

Characters outside `A-Za-z0-9_-` in the tool name become `_`. A matcher on the bare server key, such as `mcp__db__.*`, **never fires** for a plugin server ([mcp](https://code.claude.com/docs/en/mcp#plugin-provided-mcp-servers), [components](https://code.claude.com/docs/en/plugins/components#server-names-tool-names-and-reloads)). Claude Code leaves out a tool whose full name is longer than 128 characters ([mcp](https://code.claude.com/docs/en/mcp#tools-with-names-longer-than-128-characters)).

### Runtime behavior worth knowing

- **Precedence**: local, project, and user servers outrank plugin servers. Plugin servers are deduplicated by endpoint (same URL or command), not by name, so a user's own server pointing at the same URL wins outright and no fields are merged ([mcp](https://code.claude.com/docs/en/mcp#scope-hierarchy-and-precedence)).
- **Failures**: if a stdio plugin server's connection failed less than 15 minutes earlier, Claude Code skips it at startup. To retry, use **Reconnect** in `/mcp` ([mcp](https://code.claude.com/docs/en/mcp#plugin-provided-mcp-servers), [troubleshooting](https://code.claude.com/docs/en/plugins/troubleshooting#invalid-mcp-server-config-for-and-mcp-servers-that-dont-start)).
- **Reload**: with `/reload-plugins`, a server whose config didn't change keeps its connection, a changed one reconnects, and a removed one disconnects. A reload that adds or removes a plugin MCP server would invalidate the prompt cache, so Claude Code holds it back until you run `/reload-plugins --force` ([cli-reference](https://code.claude.com/docs/en/plugins/cli-reference#reloads-that-change-mcp-tools)). Without an interactive terminal, a reload doesn't connect or disconnect plugin servers.
- **Installed vs `--plugin-dir`**: installed plugins run from a cache copy, so a path that only works from your source directory breaks after install. Use `${CLAUDE_PLUGIN_ROOT}` ([troubleshooting](https://code.claude.com/docs/en/plugins/troubleshooting#invalid-mcp-server-config-for-and-mcp-servers-that-dont-start)).
- **claude.ai and Cowork**: stdio servers run in Claude Code and in local Cowork but not on claude.ai. To reach claude.ai users, reference a remote `https://` server ([components](https://code.claude.com/docs/en/plugins/components#reach-users-on-claudeai-and-cowork)).
- **Shutdown**: on macOS and Linux a stdio server gets `SIGINT`, then `SIGTERM` 100 ms later, then `SIGKILL` 400 ms after that ([mcp](https://code.claude.com/docs/en/mcp#how-claude-code-stops-a-stdio-server)).
- **Dependencies**: a marketplace install runs an automatic, script-free install of `package.json` dependencies when a supported lockfile is present. Otherwise, install them into `${CLAUDE_PLUGIN_DATA}` from a `SessionStart` hook and set `NODE_PATH` in the server's `env` ([components](https://code.claude.com/docs/en/plugins/components#install-dependencies-into-the-data-directory), [loading](https://code.claude.com/docs/en/plugins/loading#nodejs-package-dependencies)).

If you write the server yourself, [Tool search for MCP server authors](https://code.claude.com/docs/en/mcp#tool-search-for-mcp-server-authors) and [MCP output limits](https://code.claude.com/docs/en/mcp#mcp-output-limits-and-warnings) cover the per-tool `_meta` keys (`anthropic/alwaysLoad`, `anthropic/maxResultSizeChars`, `anthropic/requiresUserInteraction`) and the size limits.

### MCPB bundles

```json
{ "name": "my-plugin", "mcpServers": "./servers/db.mcpb" }
```

The server takes its name from the `name` in the bundle's manifest. If the bundle declares a required `user_config` setting that has no saved value, the server doesn't start, and the `/plugin` **Errors** tab shows `Bundled MCP server "<name>" was not started: it needs configuration`. Users set the value from `/plugin` > **Installed** > **Configure**, or with `claude plugin install --config <server>.<key>=<value>` (v2.1.285+, bundles shipped inside the plugin only) ([components](https://code.claude.com/docs/en/plugins/components#include-a-packaged-mcpb-server), [cli-reference](https://code.claude.com/docs/en/plugins/cli-reference#plugin-install)).

### Validation and load errors

`claude plugin validate` (v2.1.281+) checks MCP entries in `.mcp.json`, in a `.json` file that `mcpServers` names, and inline in the manifest ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#validate-the-manifest)):

- **Errors**: an entry Claude Code would drop at load, a `${user_config.KEY}` for an undeclared option, and a remote `url` that isn't a valid absolute URL.
- **Warnings**: an `http://` or `ws://` URL to a non-loopback host, and a header value that looks like a literal credential.

At load, a bad server shows `Invalid MCP server config for "<server>": <error>` in the `/plugin` **Errors** tab. To see why a server never connects, run `claude --debug` and read `~/.claude/debug/<session-id>.txt` ([troubleshooting](https://code.claude.com/docs/en/plugins/troubleshooting#invalid-mcp-server-config-for-and-mcp-servers-that-dont-start)).

---

## LSP servers

An LSP server gives Claude diagnostics after each edit and a read-only `LSP` tool for code navigation ([code-intelligence](https://code.claude.com/docs/en/plugins/code-intelligence#see-what-claude-gains)). Before writing one, check whether an [official code intelligence plugin](https://code.claude.com/docs/en/plugins/code-intelligence#install-a-code-intelligence-plugin) already covers the language.

`.lsp.json` at the plugin root maps each server name directly to its config, **with no wrapper object** ([components](https://code.claude.com/docs/en/plugins/components#lsp-servers)):

```json
{
  "gopls": {
    "command": "gopls",
    "args": ["serve"],
    "extensionToLanguage": { ".go": "go" }
  }
}
```

The `lspServers` manifest key takes the same map inline, a `.json` file path, or an array of either. `.lsp.json` loads first, and a name declared later replaces an earlier one ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#lspservers)).

Each config is a strict object ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#lspservers)):

| Field | Required | Type | Default | Notes |
| :- | :- | :- | :- | :- |
| `command` | Yes | string | | Binary name, started from the user's `PATH`. No spaces unless it starts with `/`. Put arguments in `args` |
| `extensionToLanguage` | Yes | object | | At least one entry. Keys start with `.` and values are LSP language IDs |
| `args` | No | array | | |
| `transport` | No | `"stdio"` or `"socket"` | `"stdio"` | `socket` is accepted, but every server runs over stdio |
| `env` | No | object | | |
| `initializationOptions` | No | object | | Sent in the initialize request |
| `settings` | No | object | | Sent with `workspace/didChangeConfiguration` |
| `workspaceFolder` | No | string | | |
| `startupTimeout` | No | positive integer (ms) | unset (wait) | When set, a server that doesn't start in time is stopped |
| `shutdownTimeout` | No | positive integer (ms) | `60000` (v2.1.333+) | After this, the process is terminated |
| `requestTimeout` | No | positive integer (ms) | `60000` | v2.1.288+ |
| `restartOnCrash` | No | boolean | `true` | Also controls restarts after a startup timeout |
| `maxRestarts` | No | integer >= 0 | three, per [components](https://code.claude.com/docs/en/plugins/components#configure-a-slow-language-server) | |
| `diagnostics` | No | boolean | `true` | Push diagnostics into context after edits |

`${...}` resolves in `command`, `args`, `env`, and `workspaceFolder`. The process receives `CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, and `CLAUDE_PROJECT_DIR`, and `${user_config.KEY}` substitutes in LSP config ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)).

Gotchas ([components](https://code.claude.com/docs/en/plugins/components#lsp-servers)):
- **`claude plugin validate` passes an invalid `.lsp.json`.** Load the plugin and check the `/plugin` **Errors** tab for `Invalid LSP server config for ".lsp.json"`. One bad entry skips the whole file.
- The plugin doesn't install the binary. When the binary is missing, the Errors tab shows `Executable not found in $PATH: "<binary>"` and `claude --debug` logs `LSP server <name> failed to start` ([troubleshooting](https://code.claude.com/docs/en/plugins/troubleshooting#language-server-doesnt-start)). Document the install command in your README.
- Each extension gets one server, the first one registered. The other server shows the warning `LSP server "<name>" is not used for <ext> files`.
- stdout carries protocol messages only (headers up to 64 KiB, body up to 32 MiB). Non-protocol output disconnects the server and counts as a crash. Log to stderr.
- For a slow server, leave `startupTimeout` unset and raise `requestTimeout` ([components](https://code.claude.com/docs/en/plugins/components#configure-a-slow-language-server)).
- A server starts the first time Claude edits a file with a matching extension. Plugin language servers don't start in cloud sessions ([code-intelligence](https://code.claude.com/docs/en/plugins/code-intelligence#install-a-code-intelligence-plugin)).

---

## Output styles

Save each style as `output-styles/<name>.md`. It appears in `/output-style` as `<plugin>:<name>` ([components](https://code.claude.com/docs/en/plugins/components#themes-and-output-styles)). `outputStyles` accepts files or directories and replaces the default scan ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#path-only-fields)).

```markdown
---
name: terse
description: Answer in as few words as possible
keep-coding-instructions: true
---

Keep every reply short. Skip preambles and summaries.
```

Frontmatter fields are all optional. A misspelled field is ignored silently. If the YAML doesn't parse, the style loads under its file name with no fields set ([output-styles](https://code.claude.com/docs/en/output-styles#frontmatter-reference)):

| Field | Default | Notes |
| :- | :- | :- |
| `name` | file name | Shown in the picker |
| `description` | none | Shown in the picker |
| `keep-coding-instructions` | `false` | Keeps Claude Code's software-engineering instructions. Only affects the full system prompt ([output-styles](https://code.claude.com/docs/en/output-styles#how-output-styles-work)) |
| `force-for-plugin` | `false` | Plugin styles only. Applies the style whenever the plugin is enabled and overrides the user's `outputStyle`. If several plugins set it, the first loaded wins |

A style applies to the main conversation and forks, not to other subagents. The terminal reads style files at startup, so restart after editing one ([output-styles](https://code.claude.com/docs/en/output-styles#create-a-custom-output-style)). Use `force-for-plugin` sparingly, because it overrides the user's own choice.

## Themes

Save each color theme as `themes/<slug>.json` in the [custom theme](https://code.claude.com/docs/en/terminal-config) format. It appears in `/theme` under the file's `name`, marked as coming from the plugin. Plugin themes are read-only, and a user's edit is saved as a copy in their own themes directory. Set `experimental.themes` to replace the default scan ([components](https://code.claude.com/docs/en/plugins/components#themes-and-output-styles), [manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#fields)).

```json
{
  "name": "Dracula",
  "base": "dark",
  "overrides": { "claude": "#bd93f9", "error": "#ff5555" }
}
```

---

## Monitors

A monitor is a shell command that runs in the background for the session. Its output reaches Claude as notifications. Declare monitors as an array in `monitors/monitors.json`, or in `experimental.monitors` (a `.json` path or the inline array), which replaces the default file ([components](https://code.claude.com/docs/en/plugins/components#monitors), [manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#monitors)):

```json
[
  {
    "name": "deploy-status",
    "command": "\"${CLAUDE_PLUGIN_ROOT}\"/scripts/poll-deploy.sh",
    "description": "Deployment status changes",
    "when": "on-skill-invoke:deploy"
  }
]
```

| Field | Required | Notes |
| :- | :- | :- |
| `name` | Yes | Unique within the plugin |
| `command` | Yes | Runs in a shell, in the session's working directory, as a persistent process |
| `description` | Yes | Shown in the task panel and in notification summaries |
| `when` | No | `"always"` (default) starts at session start and on plugin reload. `"on-skill-invoke:<skill>"` starts the first time that skill runs |

Limits ([components](https://code.claude.com/docs/en/plugins/components#monitors)):
- Not started in non-interactive (`-p`) mode.
- Runs with the user's full permissions, outside the sandbox.
- `command` can use the path variables and `${ENV_VAR}`, but **never `${user_config.*}`**. A monitor that references one doesn't start, and monitors get no `CLAUDE_PLUGIN_OPTION_<KEY>` ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#fields-that-run-through-a-shell)). Put the path variable in double quotes ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators)).
- With feature-flag fetching off (Bedrock, Claude Platform on AWS, Google Cloud's Agent Platform, Foundry, `DISABLE_TELEMETRY`, or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`), monitors need v2.1.310+.
- Disabling the plugin mid-session doesn't stop running monitors. They stop when the session ends.
- Under managed `allowManagedHooksOnly`, monitors start only for plugins force-enabled by managed settings ([settings-reference](https://code.claude.com/docs/en/settings-reference#what-runs-under-allowmanagedhooksonly)).

## Executables (`bin/`)

Files in `bin/` at the plugin root are on the Bash tool's `PATH` while the plugin is enabled, so Claude and your skills can run them as bare commands. Make them executable (`chmod +x`). They come after the user's own `PATH` entries, so they can't shadow `git` or other system commands. PowerShell commands find them only outside the sandbox. claude.ai and Cowork **refuse to install** a plugin with a top-level `bin/` directory ([components](https://code.claude.com/docs/en/plugins/components#executables)).

The path variables aren't in the Bash tool's environment. In skill or agent text, write `${CLAUDE_PLUGIN_ROOT}/...` in the Markdown body (substituted when the content loads), or put the tool in `bin/` and call it by name ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)).

---

## Channels

A channel is an MCP server that pushes outside events (chat messages, webhooks, alerts) into a session. Channels are in research preview, and Team and Enterprise organizations must enable them ([channels-reference](https://code.claude.com/docs/en/channels-reference#channels-reference)). In a plugin, a `channels` entry binds to one of the plugin's MCP servers ([manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#channels)):

```json
{
  "name": "my-plugin",
  "mcpServers": {
    "telegram": {
      "command": "node",
      "args": ["${CLAUDE_PLUGIN_ROOT}/server.js"],
      "env": { "BOT_TOKEN": "${user_config.bot_token}" }
    }
  },
  "channels": [
    {
      "server": "telegram",
      "displayName": "Telegram",
      "userConfig": {
        "bot_token": { "type": "string", "title": "Bot token", "description": "Telegram bot token", "sensitive": true }
      }
    }
  ]
}
```

| Field | Required | Notes |
| :- | :- | :- |
| `server` | Yes | Key of an MCP server in this plugin's `mcpServers` |
| `displayName` | No | Title of the configuration dialog. Defaults to the server name |
| `userConfig` | No | Same shape as top-level `userConfig`. Values substitute into `${user_config.KEY}` in the server's `env` |

The docs declare the bound server inline in `mcpServers`, as above. Whether a server that exists only in `.mcp.json` satisfies `server` isn't stated, so declare it in the manifest.

The server contract ([channels-reference](https://code.claude.com/docs/en/channels-reference#server-options)):
- Runs over stdio.
- Declares `capabilities.experimental['claude/channel']: {}`.
- Emits `notifications/claude/channel` with `content` and optional `meta` ([notification format](https://code.claude.com/docs/en/channels-reference#notification-format)).
- Two-way channels add `capabilities.tools: {}` and a reply tool.
- Can opt in to [permission relay](https://code.claude.com/docs/en/channels-reference#relay-permission-prompts).
- Should [gate inbound messages on sender identity](https://code.claude.com/docs/en/channels-reference#gate-inbound-messages).

Users enable a channel per session with `--channels plugin:<name>@<marketplace>`. A channel from your own marketplace also needs `--dangerously-load-development-channels plugin:<name>@<marketplace>` (interactive sessions only), unless an organization lists it in `allowedChannelPlugins` ([channels-reference](https://code.claude.com/docs/en/channels-reference#package-as-a-plugin), [test during the preview](https://code.claude.com/docs/en/channels-reference#test-during-the-research-preview)).

## Workflows

`workflows/` holds [workflow](https://code.claude.com/docs/en/workflows) `.js` files. Each one exports a `meta` object (`name`, `description`) followed by a script body that orchestrates subagents, and it runs as `/<plugin>:<name>`. The `workflows` key accepts files or directories and replaces the default scan ([components](https://code.claude.com/docs/en/plugins/components#explore-the-plugin-directory), [manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference#fields)).

```javascript
export const meta = {
  name: 'audit-routes',
  description: 'Audit every route handler for missing auth checks',
}

const found = await agent('List every .ts file under src/routes/.', {
  schema: { type: 'object', required: ['files'], properties: { files: { type: 'array', items: { type: 'string' } } } },
})
const audits = await pipeline(found.files, file =>
  agent(`Audit ${file} for missing authentication checks.`, { label: file }),
)
return audits.filter(Boolean)
```

## Status line

The docs describe no plugin component or manifest key for a status line. `statusLine` is a settings key ([statusline](https://code.claude.com/docs/en/statusline#manually-configure-a-status-line)). A mod can show a persistent line under the prompt with `$.ui.status(text)` ([mods api](https://code.claude.com/docs/en/plugins/mods/api#show-something-without-starting-a-turn)).

---

## Mods (brief)

A mod is a plugin whose JavaScript or TypeScript **hooks module** registers event handlers that run inside Claude Code. A mod can observe, rewrite, or answer events such as tool calls, prompts, and commands, and it can draw in the interface: panes, a band above the prompt, toasts, and restyled spinners or rows. Mods need v2.1.287+ in the terminal (Desktop v2.1.286+) and are on by default ([mods overview](https://code.claude.com/docs/en/plugins/mods/overview#turn-mods-on-or-off)). On mod pages, "hook" means a mod handler, and hooks configured in settings files are called "settings hooks".

The minimal layout ([mods reference](https://code.claude.com/docs/en/plugins/mods/reference#files)):

```text
first-mod/
├── .claude-plugin/plugin.json
└── hooks/
    ├── hooks.json      # { "description": "...", "modules": ["./register.js"] }
    └── register.js     # export function register(on, options) { ... }
```

- `hooks/hooks.json` declares the module with `modules`, an array of **one** path relative to that file. The `modules` key is what makes the plugin a mod, and the same file can still hold settings hooks under `hooks`.
- The module is an ES module (`.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, or `.tsx`) that exports `register(on, options)`. `options` holds the manifest's `userConfig` values, with defaults filled in. No build step is needed ([create](https://code.claude.com/docs/en/plugins/mods/create#write-a-mod-yourself)).
- Manifest field `types` points to a `.d.ts` file that declares `$.state` values and added namespaces. It defaults to `types/index.d.ts`, and leaving it out of the manifest needs v2.1.299+.
- A tool the mod registers is named `mcp__<plugin>__<name>`, with no `plugin_` prefix and no server segment ([mods api](https://code.claude.com/docs/en/plugins/mods/api#add-a-tool)).

Develop and check:
- `claude --plugin-dir ./first-mod` hot-reloads the module after each edit and writes type declarations into `.claude-plugin/types/` ([create](https://code.claude.com/docs/en/plugins/mods/create#get-type-definitions-for-your-version)).
- `claude plugin validate ./first-mod` statically analyzes the module and prints `hooks:` and `calls:` lines. A missing `hooks:` line means `hooks.json` has no `modules` key.
- For the analysis to find every hook and call, write event names as string literals, write every `$` call in full (no aliasing or destructuring of `$`), use top-level `import` declarations only, and don't use `require` or dynamic `import()` ([create](https://code.claude.com/docs/en/plugins/mods/create#check-what-claude-code-reads-from-your-mod)).
- `claude plugin test [dir]` runs `*.test.ts`/`*.test.tsx` files with no session or network ([cli-reference](https://code.claude.com/docs/en/plugins/cli-reference#plugin-test), [test a mod](https://code.claude.com/docs/en/plugins/mods/test#write-a-test)).

Trust and switches:
- Mods run unsandboxed, with the user's permissions ([what a mod can reach](https://code.claude.com/docs/en/plugins/mods/overview#what-a-mod-can-reach)).
- `disableAllHooks`, `--safe-mode`, and the organization setting `allowManagedModsOnly` stop a mod. With `disableAllHooks` and `allowManagedModsOnly`, the plugin's skills, commands, agents, and MCP servers still load.
- `claude plugin validate` fails a plugin `name` that looks like one of Anthropic's own, such as one starting with `claude-` ([share your mod](https://code.claude.com/docs/en/plugins/mods/create#share-your-mod)).

Go deeper: [overview](https://code.claude.com/docs/en/plugins/mods/overview), [create](https://code.claude.com/docs/en/plugins/mods/create), [events](https://code.claude.com/docs/en/plugins/mods/events), [API](https://code.claude.com/docs/en/plugins/mods/api), [interface](https://code.claude.com/docs/en/plugins/mods/interface), [test](https://code.claude.com/docs/en/plugins/mods/test), [troubleshoot](https://code.claude.com/docs/en/plugins/mods/troubleshoot), [reference](https://code.claude.com/docs/en/plugins/mods/reference). To choose between a mod, a settings hook, a skill, and an MCP server, see [Compare mods, settings hooks, skills, and MCP servers](https://code.claude.com/docs/en/plugins/mods/overview#compare-mods-settings-hooks-skills-and-mcp-servers).

---

## Sources

- https://code.claude.com/docs/en/plugins/components
- https://code.claude.com/docs/en/plugins/manifest-reference
- https://code.claude.com/docs/en/mcp
- https://code.claude.com/docs/en/plugins/code-intelligence
- https://code.claude.com/docs/en/output-styles
- https://code.claude.com/docs/en/channels-reference
- https://code.claude.com/docs/en/plugins/troubleshooting
- https://code.claude.com/docs/en/plugins/cli-reference
- https://code.claude.com/docs/en/plugins/loading
- https://code.claude.com/docs/en/settings-reference
- https://code.claude.com/docs/en/statusline
- https://code.claude.com/docs/en/plugins/mods/overview , /create , /reference , /api , /test
