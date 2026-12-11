# Plugin manifest (`plugin.json`)

This is a compact companion to the official [plugin manifest reference](https://code.claude.com/docs/en/plugins/manifest-reference#manifest-file). It covers every `plugin.json` field, the name rules, component paths, `userConfig`, the path variables, and the standard layout.

- Starter manifest: [`../templates/plugin-manifest.json`](../templates/plugin-manifest.json)
- Hook events and handler fields: [hooks-schema.md](hooks-schema.md)
- Marketplace entries, `strict` mode, and source types: [marketplace-schema.md](marketplace-schema.md)
- Skill, command, and agent frontmatter: [skill-agent-frontmatter.md](skill-agent-frontmatter.md)
- What MCP, LSP, monitors, themes, channels, workflows, and mods do at runtime: [other-components.md](other-components.md)
- Installing, versions, updates, and team settings: [../best-practices/distribution.md](../best-practices/distribution.md)

## When you need a manifest

- **The manifest is optional.** Without it, Claude Code loads the components it finds in the [standard layout](#standard-layout). The plugin name then comes from the marketplace entry, or from the directory name when you load the plugin with `--plugin-dir`. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#manifest-file)
- **Write one** when you want metadata, a component outside its default location, `userConfig`, or an inline component definition.
- **Location:** `.claude-plugin/plugin.json` under the plugin root. Only `plugin.json` goes inside `.claude-plugin/`. Components saved there don't load. [Docs](https://code.claude.com/docs/en/plugins/create#plugin-layout)

A minimal valid manifest:

```json
{
  "name": "my-plugin"
}
```

`claude plugin validate` warns when `version`, `description`, or `author` is missing, so a published plugin should set all three. The [template](../templates/plugin-manifest.json) does. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#validate-the-manifest)

## Metadata fields

`name` is the only required key. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#fields)

| Field | Type | Required | Default / allowed | Notes |
| :- | :- | :- | :- | :- |
| `name` | string | Yes | See [Name rules](#name-rules) | Every component is namespaced under it. The agent `reviewer` in `deploy-tools` is `deploy-tools:reviewer` |
| `displayName` | string | No | Any text, including spaces and any casing | Shown in the UI in place of `name`. It isn't used for namespacing or lookup. A marketplace entry's `displayName` takes precedence |
| `version` | string | No | Any string. It isn't checked against semver | Setting it pins users to that version until you change it. See [Version](#version) |
| `description` | string | No | | Short summary. Missing: validate warning |
| `author` | object | No | `name` (required), `email`, `url` | An object, not a string. A type mismatch fails validation. Missing: validate warning |
| `homepage` | string | No | Must parse as a URL | Documentation URL |
| `repository` | string | No | Not validated | Source repository URL |
| `license` | string | No | SPDX identifier, such as `MIT` or `Apache-2.0` | |
| `keywords` | array of strings | No | | Discovery tags |
| `$schema` | string | No | | JSON Schema URL for editor autocomplete. Ignored at load time. The docs don't give a URL for `plugin.json` |
| `metadata` | object | No | Free-form | For your own data, such as catalog fields. Claude Code doesn't read it |
| `icon` | string | No | Path to an image inside the plugin, such as `./logo.png` | [Directory listing field](#directory-listing-fields) |
| `documentationUrl`, `supportUrl`, `privacyPolicyUrl`, `termsOfServiceUrl` | string | No | An `https://` URL | [Directory listing fields](#directory-listing-fields) |
| `defaultEnabled` | boolean | No | `true` | Whether the plugin starts enabled when the user hasn't set it in [`enabledPlugins`](https://code.claude.com/docs/en/settings-reference#enabledplugins). A marketplace entry's value overrides it. See [`defaultEnabled`](#defaultenabled) |
| `engines` | object | No | `{ "claude-code": "<semver range>" }`, such as `">=2.1.400"` | The Claude Code versions the plugin works on. Requires v2.1.323+. Versions v2.0.15 through v2.1.75 reject a manifest that has this field (`Unrecognized key`), so leave it out to support them |
| `dependencies` | array of strings or objects | No | `"name"`, `"name@marketplace"`, or `{ "name", "version", "marketplace" }` | Plugins that must be enabled for this one to work. See [Dependencies](#dependencies) |
| `network` | object | No | `{ "hosts": ["api.example.com"] }` | The hosts the plugin reaches, in `sandbox.network.allowedDomains` syntax. `claude plugin validate` lists them. It doesn't allow or block any host. Requires v2.1.328+ |

Component fields (`skills`, `commands`, `agents`, `hooks`, `mcpServers`, `lspServers`, `outputStyles`, `workflows`, `experimental`, `userConfig`, `channels`, `types`) are in [Component fields](#component-fields).

### Name rules

From [`name`](https://code.claude.com/docs/en/plugins/manifest-reference#name):

- **Hard rules:** the name must be non-empty and contain no spaces, `@`, `:`, path separators, control characters, or bidirectional-formatting characters.
- **Kebab-case:** use it. A name that isn't kebab-case gets a validate warning, not an error.
- **Reserved names:** `claude plugin validate` checks that the name doesn't pass as one of Anthropic's own plugins. The check ignores case and treats any run of separators as one.

| Name | Result |
| :- | :- |
| Starts with `claude-`, `anthropic-`, `anthropics-`, or `cc-plugin-` | Error |
| Is exactly `claude`, `anthropic`, `anthropics`, `claude-code`, or `claude-mods` | Error |
| Puts `official` beside `claude` or `anthropic`, such as `official-claude-tools` | Error |
| Has `claude`, `anthropic`, or `anthropics` as a whole word anywhere else, such as `mcp-for-claude` | Warning |

The error reads `Plugin name "<name>" is reserved: it passes as one of Anthropic's own`. `claude plugin init` and `claude plugin tag` refuse a name that draws this error, although Claude Code still installs and loads such a plugin.

A marketplace plugin can have two names. The entry name in `marketplace.json` is the install and `enabledPlugins` key. The manifest `name` is what components are namespaced under. Keep them the same unless you have a reason not to. [Docs](https://code.claude.com/docs/en/plugins/loading#entry-name-and-manifest-name)

For naming guidance beyond these rules, see [../best-practices/naming-conventions.md](../best-practices/naming-conventions.md).

### Version

- **Format:** any string. It isn't checked against semver. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#version)
- **Resolution order** for every marketplace source type except `command`: the manifest `version`, then the marketplace entry's `version`, then a value derived from the source, such as the 12-character commit SHA for `github`, `url`, and `git-subdir` sources. [Docs](https://code.claude.com/docs/en/plugins/loading#how-claude-code-computes-the-version)
- **Pinning:** while the manifest pins `"version": "1.0.0"`, every user stays on the cached copy until you change the string, however many commits you push. To let users track commits instead, leave `version` out of both `plugin.json` and the marketplace entry.
- **Set it in one place only.** If you set it in both, the `plugin.json` value wins, and `claude plugin validate` reports the mismatch as `Entry declares version "<a>" but <path>/plugin.json says "<b>"`. [Docs](https://code.claude.com/docs/en/plugins/host-marketplace#release-a-new-version)
- **Not pinned by this field:** a plugin with a `command` source, a plugin from a marketplace hosted on claude.ai, and a plugin loaded in place from a marketplace that was added from a local path. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#version)

Release and update mechanics are covered in [../best-practices/distribution.md](../best-practices/distribution.md).

### `defaultEnabled`

From [`defaultEnabled`](https://code.claude.com/docs/en/plugins/manifest-reference#defaultenabled):

- The same field in the marketplace entry overrides the manifest value.
- When a user installs a marketplace plugin and it starts enabled, the marketplace plugins it depends on also start enabled, even if they set `defaultEnabled: false`.
- Once a user's `enabledPlugins` entry is written, it persists across updates. Changing `defaultEnabled` in a later release doesn't affect existing users.

### Dependencies

Each entry is a string or an object. [Docs](https://code.claude.com/docs/en/plugins/dependencies#declare-a-dependency-with-a-version-constraint)

| Form | Meaning |
| :- | :- |
| `"audit-logger"` | Any version, resolved in this plugin's own marketplace |
| `"audit-logger@other-marketplace"` | Any version, resolved in another marketplace |
| `{ "name": "secrets-vault", "version": "~2.1.0" }` | Constrained to a semver range. `name` is required. `version` and `marketplace` are optional strings |

```json
{
  "name": "deploy-kit",
  "version": "3.1.0",
  "dependencies": [
    "audit-logger",
    { "name": "secrets-vault", "version": "~2.1.0" }
  ]
}
```

- A range doesn't match pre-release versions such as `2.0.0-beta.1` unless you opt in with a pre-release suffix, such as `^2.0.0-0`.
- For a git-backed dependency, ranges resolve against release tags. `claude plugin tag` creates `{name}--v{version}` tags. [Docs](https://code.claude.com/docs/en/plugins/dependencies#create-a-release-tag)
- **Cross-marketplace dependencies** need the target marketplace in `allowCrossMarketplaceDependenciesOn` in the root marketplace's `marketplace.json`. If it isn't listed and the dependency is declared in `plugin.json`, the install completes without the dependency and your plugin then fails to load. [Docs](https://code.claude.com/docs/en/plugins/dependencies#depend-on-a-plugin-from-another-marketplace)

Dependency resolution, auto-install, and pruning are covered in [../best-practices/distribution.md](../best-practices/distribution.md).

### Directory listing fields

`icon`, `documentationUrl`, `supportUrl`, `privacyPolicyUrl`, and `termsOfServiceUrl` are read only by Anthropic's plugin directory when you submit the plugin. Claude Code ignores them at load time. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#directory-listing-fields)

- Set them only in `plugin.json`. In a marketplace entry, `claude plugin validate` reports each one as an unknown field.
- Before v2.1.281, `claude plugin validate` printed an `Unknown field` warning for each one even in `plugin.json`, so a `--strict` run fails on those versions.

## Component fields

Each component has a default location (see [Standard layout](#standard-layout)). Set a component key only when you need a non-default path, inline config, or an extra location. Then check the "Combines with default" column, because setting some keys turns off the default scan. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#fields)

| Field | Type | Default location | Combines with default | Notes |
| :- | :- | :- | :- | :- |
| `skills` | path or array of paths | `skills/` | **Adds** | Directories only. Each is a directory of `<name>/SKILL.md` folders or one folder that holds `SKILL.md` directly. `"."` names the plugin root |
| `commands` | path, array of paths, or object map | `commands/` | **Replaces** | Flat `.md` command files, directories of them, or an [object map](#commands-object-map). Commands are the older form of skills. Prefer `skills/` for new plugins |
| `agents` | path or array of paths | `agents/` | **Replaces** | Agent `.md` files only. **Directories aren't accepted** |
| `hooks` | path, object, or array of either | `hooks/hooks.json` | **Merges** | `.json` hook files or an inline event map. See [Hooks](#hooks) |
| `mcpServers` | path, object, or array of either | `.mcp.json` | **Merges** | `.json` files, `.mcpb`/`.dxt` bundle paths or `https://` URLs, or inline configs. A server name declared later replaces an earlier one |
| `lspServers` | path, object, or array of either | `.lsp.json` | **Merges** | `.json` files or inline configs. A server name declared later replaces an earlier one. See [LSP server configs](#lsp-server-configs) |
| `outputStyles` | path or array of paths | `output-styles/` | **Replaces** | Files or directories |
| `workflows` | path or array of paths | `workflows/` | **Replaces** | Workflow `.js` files or directories |
| `experimental.themes` | path or array of paths | `themes/` | **Replaces** | Files or directories. A top-level `themes` key still loads, with a validate warning |
| `experimental.monitors` | path or inline array | `monitors/monitors.json` | **Replaces** | See [Monitors](#monitors). A top-level `monitors` key still loads, with a validate warning |
| `experimental.evals` | path or array of paths | `evals/` | n/a | Directory of eval cases. It isn't a component path, so `./` is optional. Only the first array entry is used. `claude plugin eval --eval-dir` overrides it. [Docs](https://code.claude.com/docs/en/plugin-evals#use-a-different-eval-directory) |
| `userConfig` | object | n/a | n/a | See [User configuration](#user-configuration) |
| `channels` | array of objects | n/a | n/a | See [Channels](#channels) |
| `types` | path | `types/index.d.ts` | n/a | A `.d.ts` file that declares a mod's `$.state` values and `$` nouns. Leaving `types` out and relying on the default requires v2.1.299+. [Docs](https://code.claude.com/docs/en/plugins/mods/reference#files) |

The `experimental` container holds `themes`, `monitors`, and `evals`. The docs say their manifest shape may still change.

### Replace, add, or merge

From [How each key combines with its default location](https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location):

- **Replaces:** `commands`, `agents`, `outputStyles`, `workflows`, `experimental.themes`, `experimental.monitors`. When the key is set, the default folder isn't scanned. To keep the default and add more, list it explicitly: `"commands": ["./commands/", "./extras/"]`.
- **Adds:** `skills`. The `skills/` directory is still scanned, and the listed directories load alongside it.
- **Merges:** `hooks`, `mcpServers`, `lspServers`. The default file loads first, and what the manifest declares merges into it.

If the default folder exists and you also set the key that replaces it, the folder is ignored, and `claude plugin list` and `/plugin` show `Default <folder>/ folder is ignored because the manifest sets "<key>"`. You can avoid the warning by pointing the key at paths inside that folder, such as `"commands": ["./commands/deploy.md"]`.

Setting a component key isn't an error in itself. The common mistake is setting a **replacing** key without realizing the default folder stops loading.

### Path rules

From [Path rules](https://code.claude.com/docs/en/plugins/manifest-reference#path-rules) and [Containment and existence](https://code.claude.com/docs/en/plugins/manifest-reference#containment-and-existence):

- **Prefix:** every component path is relative to the plugin root and starts with `./`. `commands/foo.md` fails validation. The exceptions are `skills`, which also accepts `"."`, and `mcpServers`, which also accepts an `https://` bundle URL.
- **Type:** `agents` entries must be `.md` files, and `skills` entries must be directories. A `skills` entry that points at `SKILL.md` fails with `Path is a file; skills entries must be directories containing SKILL.md`. [Docs](https://code.claude.com/docs/en/plugins/troubleshooting#claude-plugin-validate-reports-errors)
- **Existence:** a missing path doesn't load. Validate reports `Path not found`, and the `/plugin` **Errors** tab shows `<component> path not found: <path>`.
- **Containment:** a path that resolves outside the plugin root doesn't load (`<component> path escapes plugin directory: <path>`). Validate reports a path containing `..` as `Path contains ".." which could be a path traversal attempt`.
- **Symlinks** that lead outside the plugin are rejected, except links between plugins within one marketplace. [Docs](https://code.claude.com/docs/en/plugins/loading#paths-that-escape-the-plugin-directory)
- **Separators:** on macOS and Linux, a path that contains a backslash is rejected. Use forward slashes.
- **Copied installs:** a marketplace install copies only the plugin directory into the cache, so a script that reads `../shared` won't find it. [Docs](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins)
- **Validator coverage:** `claude plugin validate` checks `outputStyles`, `lspServers`, `monitors`, and `themes` paths on v2.1.283+.

### `commands` object map

Each key becomes the command name after the plugin prefix, so `"about"` in `deploy-tools` runs as `/deploy-tools:about`. Each value sets **exactly one** of `source` or `content`. Setting both or neither fails validation. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#commands)

| Field | Type | Required | Notes |
| :- | :- | :- | :- |
| `source` | string | One of `source`/`content` | Path to the command's Markdown file, relative to the plugin root |
| `content` | string | One of `source`/`content` | Inline Markdown body |
| `description` | string | No | Shown for the command |
| `argumentHint` | string | No | Shown after the command name, such as `[env]` |
| `model` | string | No | Default model for the command |
| `allowedTools` | array of strings | No | Tools the command may use without prompting |

```json
{
  "commands": {
    "status": { "source": "./commands/status.md", "argumentHint": "[env]" },
    "about": { "content": "Explain what this plugin provides.", "description": "Describe this plugin" }
  }
}
```

The object map also replaces the `commands/` scan. List every command you want in it.

### Hooks

From [`hooks`](https://code.claude.com/docs/en/plugins/manifest-reference#hooks):

- **The default file loads on its own.** `hooks/hooks.json` loads whenever it exists. Use the `hooks` key only for **additional** hook files or inline hooks. They merge with `hooks/hooks.json`.
- **A hooks file needs the wrapper.** It puts the event map under a top-level `"hooks"` key. A file without that wrapper fails to load.
- **An inline object has no wrapper.** It is the event map itself.

```json
{
  "hooks": [
    "./config/extra-hooks.json",
    {
      "PostToolUse": [
        {
          "matcher": "Write|Edit",
          "hooks": [
            { "type": "command", "command": "\"${CLAUDE_PLUGIN_ROOT}/scripts/format.sh\"" }
          ]
        }
      ]
    }
  ]
}
```

Events, matchers, handler types, exit codes, and decision control are in [hooks-schema.md](hooks-schema.md). A `modules` key in `hooks/hooks.json` that points at a JavaScript hooks module makes the plugin a mod. See [other-components.md](other-components.md) and the [mods reference](https://code.claude.com/docs/en/plugins/mods/reference#files).

### MCP servers

Claude Code loads `.mcp.json` first, then each shape declared in `mcpServers` in order. A server name declared later replaces an earlier one. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#mcpservers)

| Shape | Example | Behavior |
| :- | :- | :- |
| `.json` file path | `"./mcp/servers.json"` | Read as an `mcpServers` map |
| Bundle path | `"./bundle.mcpb"` | Extracted from `.mcpb` or `.dxt`, then its server config is read |
| Bundle URL | `"https://example.com/server.mcpb"` | Downloaded, then extracted and read the same way |
| Inline map | `{ "deploy-api": { "command": "node", "args": ["${CLAUDE_PLUGIN_ROOT}/server.js"] } }` | Server configs keyed by name |

A bundle path or URL must end in `.mcpb` or `.dxt`. On v2.1.281+, validate also checks each MCP server entry. It reports an error for an entry that would be dropped, a `${user_config.KEY}` with no matching option, or an invalid remote `url`. It warns about `http://`/`ws://` to a non-loopback host and about header values that look like literal credentials. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#validate-the-manifest)

Server config fields and runtime behavior are in [other-components.md](other-components.md).

### LSP server configs

Claude Code loads `.lsp.json` first, then each config declared in `lspServers` in order. `.lsp.json` maps server name to config, with no wrapper key. Each config is a **strict object**, so an unknown key fails validation and the plugin doesn't load. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#lspservers)

| Field | Required | Default / allowed | Notes |
| :- | :- | :- | :- |
| `command` | Yes | | Language server binary. No spaces unless it starts with `/`. Put arguments in `args` |
| `extensionToLanguage` | Yes | At least one entry. Keys start with `.` | Map of file extension to LSP language ID |
| `args` | No | | Arguments passed to the server |
| `transport` | No | `stdio` (default) or `socket` | `socket` is accepted, but every server runs over stdio |
| `env` | No | | Environment for the server process |
| `initializationOptions` | No | | Sent in the initialize request |
| `settings` | No | | Sent by `workspace/didChangeConfiguration` |
| `workspaceFolder` | No | | Workspace folder path |
| `startupTimeout` | No | Positive integer, in ms | Unset: wait until the server answers initialize |
| `shutdownTimeout` | No | Positive integer, in ms. `60000` on v2.1.333+ | |
| `requestTimeout` | No | Positive integer, in ms. `60000` | Requires v2.1.288+ |
| `restartOnCrash` | No | `true` | Also controls restart after a startup timeout |
| `maxRestarts` | No | Integer >= 0 | |
| `diagnostics` | No | `true` | Push diagnostics into context after edits |

```json
{
  "lspServers": {
    "go": { "command": "gopls", "args": ["serve"], "extensionToLanguage": { ".go": "go" } }
  }
}
```

Users must have the language server binary installed. See [other-components.md](other-components.md) and [Code intelligence](https://code.claude.com/docs/en/plugins/code-intelligence#install-a-code-intelligence-plugin).

### Monitors

`experimental.monitors` takes a `.json` file path or the inline array. With the key omitted, `monitors/monitors.json` loads if it exists. Each entry is a **strict object**. Monitors don't start when Claude Code runs with `-p`. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#monitors)

| Field | Required | Default / allowed | Notes |
| :- | :- | :- | :- |
| `name` | Yes | Unique within the plugin | |
| `command` | Yes | | Shell command run as a persistent background process in the session working directory. Quote `${CLAUDE_PLUGIN_ROOT}`. `${user_config.*}` is rejected |
| `description` | Yes | | Shown in the task panel and in notification summaries |
| `when` | No | `"always"` (default) or `"on-skill-invoke:<skill>"` | `always` starts the monitor at session start and on plugin reload. `on-skill-invoke` starts it the first time that skill runs |

```json
{
  "experimental": {
    "monitors": [
      {
        "name": "deploy-status",
        "command": "\"${CLAUDE_PLUGIN_ROOT}\"/scripts/poll-deploy.sh",
        "description": "Deployment status changes",
        "when": "on-skill-invoke:deploy"
      }
    ]
  }
}
```

## User configuration

`userConfig` declares values that Claude Code prompts the user for when the plugin is enabled, so users don't edit `settings.json` themselves. Keys are identifiers made of letters, digits, and underscores, and a key can't start with a digit. Each option is a **strict object**. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#user-configuration)

| Field | Required | Default / allowed | Notes |
| :- | :- | :- | :- |
| `type` | Yes | `string`, `number`, `boolean`, `directory`, `file` | |
| `title` | Yes | | Label in the configuration dialog |
| `description` | Yes | | Help text under the field |
| `required` | No | `true` / `false` | With `true`, the dialog rejects an empty value |
| `default` | No | String, number, boolean, or array of strings | Used when the user provides nothing |
| `options` | No | Labels of 1 to 64 characters | For a `string` that isn't `multiple` or `sensitive`. Shown as a picker. Set `default` to one of them or set `required: true`. Requires v2.1.271+. Older versions can't load a plugin that declares `options` |
| `multiple` | No | `true` / `false` | For `string`. Allows an array of strings |
| `sensitive` | No | `true` / `false` | Masks input and stores the value in secure storage instead of `settings.json` |
| `min` / `max` | No | Numbers | Bounds for `number` |

```json
{
  "userConfig": {
    "api_endpoint": {
      "type": "string",
      "title": "API endpoint",
      "description": "Your team's API endpoint",
      "required": true
    },
    "api_token": {
      "type": "string",
      "title": "API token",
      "description": "API authentication token",
      "sensitive": true
    }
  }
}
```

- **Storage:** non-sensitive values go under [`pluginConfigs`](https://code.claude.com/docs/en/settings-reference#pluginconfigs) in the user's `settings.json`. Sensitive values go to the platform's secure credential store.
- **`/config`:** each option appears as a row in `/config` (v2.1.269+), except `sensitive` options and `multiple` lists.
- **When the dialog appears:** on `/plugin install` when a `required` option has no `default` and isn't set, or on enable from `/plugin` **Installed** when any option isn't set. `/plugin configure <plugin>@<marketplace>` reopens it. The shell command `claude plugin install` never prompts, so pass `--config KEY=VALUE` instead. [Docs](https://code.claude.com/docs/en/plugins/components#when-the-configuration-dialog-appears)

### Reference a saved value

From [Reference a saved value](https://code.claude.com/docs/en/plugins/manifest-reference#reference-a-saved-value) and [Fields that run through a shell](https://code.claude.com/docs/en/plugins/manifest-reference#fields-that-run-through-a-shell):

| Where | How to read the value |
| :- | :- |
| MCP server config, LSP server config, exec-form hook `args` | `${user_config.KEY}` |
| Skill and agent content | `${user_config.KEY}`. Only non-sensitive values are substituted, and a sensitive value becomes a placeholder |
| Shell-form hook `command` | `${user_config.*}` is **rejected**, and the hook fails with an error. Read `$CLAUDE_PLUGIN_OPTION_<KEY>` (key uppercased, such as `$CLAUDE_PLUGIN_OPTION_API_TOKEN`), or switch to exec form with `args` |
| Monitor `command` | `${user_config.*}` is rejected. Monitors don't receive `CLAUDE_PLUGIN_OPTION_<KEY>`, so the script must get the value itself |
| MCP `headersHelper` | `${user_config.*}` is rejected, and no option values are in its environment |

## Channels

`channels` declares message channels, such as a bridge to a chat app. Each entry binds to one of the plugin's MCP servers and is a **strict object**. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#channels)

| Field | Required | Notes |
| :- | :- | :- |
| `server` | Yes | Key of an MCP server in this plugin's `mcpServers` |
| `displayName` | No | Title of the configuration dialog. Defaults to the server name |
| `userConfig` | No | Same shape as top-level `userConfig`. Saved values substitute into `${user_config.KEY}` in that server's `env` |

How a channel server delivers messages: [channels reference](https://code.claude.com/docs/en/channels-reference#package-as-a-plugin) and [other-components.md](other-components.md).

## Path variables

Claude Code gives plugin components three path variables. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#environment-variables)

| Variable | Resolves to | Use it for |
| :- | :- | :- |
| `${CLAUDE_PLUGIN_ROOT}` | Absolute path of the plugin's installed version | Scripts, binaries, and config bundled with the plugin. It changes on every update, so **don't write state there** |
| `${CLAUDE_PLUGIN_DATA}` | `~/.claude/plugins/data/<id>/`, created on first reference and kept across updates | `node_modules`, virtual environments, generated code, caches. `<id>` is the plugin identifier with each character other than letters, digits, `_`, and `-` replaced by `-`. Deleted by default when the plugin is uninstalled from the last place it's installed ([`--keep-data`](https://code.claude.com/docs/en/plugins/cli-reference#plugin-uninstall)) |
| `${CLAUDE_PROJECT_DIR}` | The project root | Project-local scripts and config |

### Where each variable resolves

`${...}` is substituted only in these fields. It isn't substituted in component path fields such as `commands` or `agents`, which take `./` paths. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)

| Component | Fields where `${...}` resolves | Exported to the process |
| :- | :- | :- |
| Hook commands | Anywhere in `command` and `args` | `CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, `CLAUDE_PROJECT_DIR`, `CLAUDE_PLUGIN_OPTION_<KEY>` |
| Monitor commands | Anywhere in `command` | Not exported |
| MCP `stdio` servers | `command`, `args`, `env` | `CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, `CLAUDE_PROJECT_DIR` |
| MCP `http`, `sse`, `ws` servers | `url`, `headers`, `headersHelper` | Not applicable |
| LSP servers | `command`, `args`, `env`, `workspaceFolder` | `CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, `CLAUDE_PROJECT_DIR` |
| Skill, command, and agent content | Anywhere in the Markdown body | Not applicable |

**The Bash tool doesn't get these variables.** They aren't in the environment of commands Claude runs through the Bash tool, in the main session or in a subagent. In skill, command, and agent bodies, write `${CLAUDE_PLUGIN_ROOT}` literally. Claude Code substitutes the path when it loads the content.

### Quoting

From [Quoting and path separators](https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators) and [Exec form and shell form](https://code.claude.com/docs/en/hooks#exec-form-and-shell-form):

- **Shell form** (a hook with no `args`, or a monitor command): wrap the variable in double quotes so a path with spaces stays one word. `claude plugin validate` warns about an unquoted variable in a shell-form command in a hooks file, unless the hook sets `shell` to `"powershell"`.

  ```json
  { "type": "command", "command": "\"${CLAUDE_PLUGIN_ROOT}/scripts/format.sh\"" }
  ```

- **Exec form** (a hook with `args`): `command` is spawned directly with no shell, and each `args` element is one argument, so it needs no quoting. This is also the only hook form that substitutes `${user_config.*}`.

  ```json
  { "type": "command", "command": "node", "args": ["${CLAUDE_PLUGIN_ROOT}/scripts/format.js", "--fix"] }
  ```

- **Windows:** most substituted paths use forward slashes (`C:/Users/...`). Exec-form hooks and hooks that run through PowerShell keep native backslashes.

## Standard layout

Each component type has a default location under the plugin root, which is used when the manifest doesn't point elsewhere. Add only the directories you use. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#standard-layout)

| Component | Default location | Contents |
| :- | :- | :- |
| Manifest | `.claude-plugin/plugin.json` | Metadata and configuration. Optional |
| Skills | `skills/` | One `<name>/SKILL.md` per skill. A plugin with `SKILL.md` at its root, no `skills/`, and no `skills` key loads as a single skill |
| Commands | `commands/` | Flat Markdown command files, the older form of skills. Prefer `skills/` for new plugins |
| Agents | `agents/` | Agent Markdown files. Subfolders become part of the agent name (`agents/review/security.md` is `my-plugin:review:security`) |
| Hooks | `hooks/hooks.json` | Hook configuration under a top-level `"hooks"` key. It can also hold a mod's `modules` key |
| MCP servers | `.mcp.json` | MCP server definitions |
| LSP servers | `.lsp.json` | LSP server configs keyed by name |
| Output styles | `output-styles/` | Output style Markdown files |
| Workflows | `workflows/` | Workflow `.js` files |
| Themes | `themes/` | Theme JSON files |
| Monitors | `monitors/monitors.json` | The monitors array |
| Executables | `bin/` | On the Bash tool's `PATH` while the plugin is enabled. claude.ai and Cowork don't install a plugin that has this directory |

```text
my-plugin/
├── .claude-plugin/
│   └── plugin.json        # only the manifest goes here
├── skills/
│   └── deploy/
│       └── SKILL.md
├── agents/
│   └── reviewer.md
├── hooks/
│   └── hooks.json
├── scripts/               # not a component; called by hooks via ${CLAUDE_PLUGIN_ROOT}
│   └── format.sh
├── .mcp.json
└── README.md
```

- **`CLAUDE.md` isn't loaded.** A `CLAUDE.md` at the plugin root isn't loaded as context, and validate warns about it. Put instructions in a skill.
- **Agent names from the manifest:** an agent file listed in the `agents` key loads without subfolder names. [Docs](https://code.claude.com/docs/en/plugins/components#organize-agents-in-subfolders)

Layout and structuring guidance is in [../best-practices/organization.md](../best-practices/organization.md).

## Marketplace entry vs `plugin.json`

A marketplace entry accepts every field on this page except the directory listing fields, plus its own fields such as `strict`. In brief ([docs](https://code.claude.com/docs/en/plugins/manifest-reference#marketplace-entries-and-the-manifest)):

- **No `plugin.json`:** the entry is the manifest. Write its `hooks` as an inline object.
- **`plugin.json` present:** `plugin.json` is the manifest. With `strict` unset or `true`, the entry's `commands`, `agents`, `skills`, `outputStyles`, and `themes` are appended, and its `hooks` matchers replace the manifest's for the same event. With `strict: false`, any of those component fields in the entry makes the plugin fail to load (`has conflicting manifests`).
- **Precedence:** the entry's `defaultEnabled` and display fields (such as `displayName` and `description`) win. The manifest's `version` wins. [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#metadata-precedence)

Details are in [marketplace-schema.md](marketplace-schema.md).

## Unknown fields and validation

- **Unknown top-level key:** stripped, and the plugin loads. Validate reports a warning (`Unknown field '<key>'`). [Docs](https://code.claude.com/docs/en/plugins/manifest-reference#unrecognized-fields)
- **Unknown key inside a strict object** (`userConfig` option, `channels` entry, `lspServers` config, `monitors` entry): an error, and the plugin doesn't load.

Run the official validator first. It's the authoritative check. [Docs](https://code.claude.com/docs/en/plugins/cli-reference#plugin-validate)

```bash
claude plugin validate ./my-plugin            # Validation passed / passed with warnings / failed
claude plugin validate ./my-plugin --strict   # warnings fail the run (use in CI)
claude plugin validate ./my-plugin --json     # one JSON report on stdout (v2.1.259+)
```

| Exit code | Meaning |
| :- | :- |
| `0` | `Validation passed` or `Validation passed with warnings`. With `--strict`, no warnings either |
| `1` | `Validation failed`, or a warning under `--strict` |
| `2` | The validator itself failed, such as on an unreadable path |

Exit codes are from [Output and exit codes](https://code.claude.com/docs/en/plugins/cli-reference#output-and-exit-codes). Then run `/plugin-development:validate` for the extra structure checks this toolkit adds. Validation messages and their fixes: [Troubleshoot plugins](https://code.claude.com/docs/en/plugins/troubleshooting#claude-plugin-validate-reports-errors).

## Example: custom paths that keep the defaults

```json
{
  "name": "deploy-tools",
  "version": "1.2.0",
  "description": "Deployment skills, commands, and a review agent",
  "author": { "name": "Example Team" },
  "skills": ["./extra-skills/"],
  "commands": ["./commands/", "./extra-commands/"],
  "agents": ["./agents/reviewer.md", "./agents/tester.md"],
  "hooks": "./config/extra-hooks.json"
}
```

- `skills` adds `extra-skills/` to the `skills/` scan.
- `commands` lists `./commands/` explicitly, because the key replaces the default scan.
- `agents` lists each file, because directories aren't accepted and the key replaces `agents/`.
- `hooks` names an extra file (with its own `"hooks"` wrapper). `hooks/hooks.json` still loads, so it isn't listed.

## Manifest mistakes

| Mistake | What happens | Fix |
| :- | :- | :- |
| `"author": "Jane"` | Type mismatch. Validation fails | `"author": { "name": "Jane" }` |
| `"agents": "./agents/"` | Directories aren't accepted for `agents` | List `.md` files, or omit the key and use `agents/` |
| `"skills": "./skills/review/SKILL.md"` | `Path is a file; skills entries must be directories containing SKILL.md` | Point at the directory |
| `"commands": "commands/x.md"` | Missing `./`. Validation fails | `"./commands/x.md"` |
| `"skills": ["../shared"]` | Escapes the plugin root and doesn't load | Keep components inside the plugin |
| Setting `commands` or `agents` while relying on the default folder | The default folder is ignored, with a warning | List the default folder or files explicitly |
| Components inside `.claude-plugin/` | They don't load | Move them to the plugin root |
| A hooks file without the top-level `"hooks"` key | The file fails to load | Wrap the event map in `{ "hooks": { ... } }` |
| Unquoted `${CLAUDE_PLUGIN_ROOT}` in a shell-form command | The path breaks at spaces. Validate warns | `"\"${CLAUDE_PLUGIN_ROOT}/scripts/x.sh\""`, or exec form |
| `${user_config.KEY}` in a shell-form hook or monitor | The component fails with an error | Exec-form `args`, or `$CLAUDE_PLUGIN_OPTION_<KEY>` in hooks |
| `version` set in both `plugin.json` and the marketplace entry | `plugin.json` wins. Validate reports the mismatch | Set it in one place |
| Instructions in a root `CLAUDE.md` | Not loaded. Validate warns | Move them into a skill |
| Object entries in `skills` (such as `{ "name", "allowed-tools" }`) | Not a documented form. `skills` takes paths only | Put tool settings in `SKILL.md` frontmatter. See [skill-agent-frontmatter.md](skill-agent-frontmatter.md) |

More mistakes across all component types: [../best-practices/common-mistakes.md](../best-practices/common-mistakes.md).

## Sources

- [Plugin manifest reference](https://code.claude.com/docs/en/plugins/manifest-reference#fields)
- [Add components to a plugin](https://code.claude.com/docs/en/plugins/components#reference-plugin-paths-and-store-data)
- [Create a plugin](https://code.claude.com/docs/en/plugins/create#plugin-layout)
- [Plugin loading reference](https://code.claude.com/docs/en/plugins/loading#versions-and-updates)
- [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies#declare-dependencies)
- [Host and maintain a marketplace](https://code.claude.com/docs/en/plugins/host-marketplace#release-a-new-version)
- [Marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference#strict-mode)
- [Plugin commands reference](https://code.claude.com/docs/en/plugins/cli-reference#plugin-validate)
- [Troubleshoot plugins](https://code.claude.com/docs/en/plugins/troubleshooting#claude-plugin-validate-reports-errors)
- [Hooks reference](https://code.claude.com/docs/en/hooks#exec-form-and-shell-form)
- [Mods reference](https://code.claude.com/docs/en/plugins/mods/reference#files)
