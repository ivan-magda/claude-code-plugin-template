# marketplace.json schema

`marketplace.json` defines a plugin marketplace: its name, its owner, and one entry per plugin saying where Claude Code fetches that plugin from. This file covers every field, plugin entries, source types, strict mode, reserved names, and validation messages.

Related files:

- `plugin.json` fields that an entry can also set: [plugin-manifest.md](plugin-manifest.md)
- Adding marketplaces, install scopes, updates, auto-update, and team or org settings (`extraKnownMarketplaces`, `enabledPlugins`, `strictKnownMarketplaces`): [../best-practices/distribution.md](../best-practices/distribution.md)
- Copy-ready starting file: [../templates/marketplace-manifest.json](../templates/marketplace-manifest.json)

## Location and marketplace root

- Save the file at `.claude-plugin/marketplace.json`. The directory that contains `.claude-plugin/` is the **marketplace root**. Every relative plugin source resolves from the root, not from `.claude-plugin/`. ([Marketplace file](https://code.claude.com/docs/en/plugins/marketplace-reference#marketplace-file))
- If the file lives anywhere else in the repository, users must declare the marketplace in `extraKnownMarketplaces` with `path` set on its source, because `claude plugin marketplace add` has no option for it.
- A user can register only one marketplace per `name`. Pick a name other authors are unlikely to choose. ([Host your marketplace](https://code.claude.com/docs/en/plugins/create-marketplace#host-your-marketplace))
- Unknown keys at the top level or in an entry are ignored at load time, so a typo loads silently. `claude plugin validate` reports each one as a warning.

Two common layouts:

| Layout | Entry `source` | Notes |
|---|---|---|
| Several plugins in one repo | `"./plugins/<name>"` | Plugin directories live under the marketplace root ([Create a marketplace](https://code.claude.com/docs/en/plugins/create-marketplace#create-a-marketplace)) |
| One plugin, its own repo | `"./"` | `marketplace.json` sits beside `plugin.json` in `.claude-plugin/` ([Add the marketplace file to your repository](https://code.claude.com/docs/en/plugins/publish#add-the-marketplace-file-to-your-repository)) |

## Minimal file

```json
{
  "name": "my-marketplace",
  "description": "Plugins for my team",
  "owner": {
    "name": "Your Name"
  },
  "plugins": [
    {
      "name": "my-first-plugin",
      "source": "./plugins/my-first-plugin",
      "description": "A greeting plugin to learn the basics"
    }
  ]
}
```

This is the docs walkthrough file. It passes `claude plugin validate` with no warnings. ([Create a marketplace](https://code.claude.com/docs/en/plugins/create-marketplace#create-a-marketplace))

## Top-level fields

`name`, `owner`, and `plugins` are required. ([Top-level fields](https://code.claude.com/docs/en/plugins/marketplace-reference#top-level-fields))

| Field | Type | Required | Default / allowed | Notes |
|---|---|---|---|---|
| `name` | string | yes | Letters, digits, `.`, `_`, `-`; starts with a letter or digit; no `..` | Marketplace id. Users type it after `@`: `my-plugin@my-marketplace`. See [Name rules and reserved names](#name-rules-and-reserved-names) |
| `owner` | object | yes | `name` required; `email`, `url` optional | Maintainer info. Empty `owner.name` fails with `Author name cannot be empty` |
| `plugins` | array | yes | Plugin entries | Each entry is validated on its own, so one invalid entry doesn't fail the marketplace. An empty array warns `Marketplace has no plugins defined` |
| `$schema` | string | no | URL | Editor autocomplete only. Ignored at load time. The docs don't publish a marketplace schema URL |
| `description` | string | no | | Shown to users. `claude plugin validate` warns when it's missing |
| `version` | string | no | | Version of the marketplace manifest |
| `metadata.description`, `metadata.version` | string | no | | Alternate location for `description` and `version` |
| `metadata.pluginRoot` | string | no | Relative path inside the marketplace | Directory that **bare** source names resolve under. See [Bare names under pluginRoot](#bare-names-under-pluginroot) |
| `forceRemoveDeletedPlugins` | boolean | no | not stated | When `true`, a plugin you drop from `plugins` (and don't list in `renames`) is uninstalled from users' user, project, and local scopes at their next session start. Plugins installed only by managed settings stay. ([Uninstall removed plugins](https://code.claude.com/docs/en/plugins/host-marketplace#uninstall-removed-plugins-from-users-machines)) |
| `allowCrossMarketplaceDependenciesOn` | array of strings | no | Marketplace names | Marketplaces whose plugins may be installed as dependencies of this marketplace's plugins. ([Depend on a plugin from another marketplace](https://code.claude.com/docs/en/plugins/dependencies#depend-on-a-plugin-from-another-marketplace)) |
| `renames` | object | no | `"<old-name>": "<new-name>"` or `null` | Migrates users after a rename or removal. See [Renames](#renames) |

The docs don't state a default for `forceRemoveDeletedPlugins`; they describe only what `true` does.

### Name rules and reserved names

Marketplace `name` (from [Top-level fields](https://code.claude.com/docs/en/plugins/marketplace-reference#top-level-fields) and [Reserved names](https://code.claude.com/docs/en/plugins/marketplace-reference#reserved-names)):

- Allowed characters: letters, digits, `.`, `_`, `-`, starting with a letter or digit, no `..`. Validation fails any other name, because Claude Code can't install plugins from such a marketplace. Kebab-case is the safe choice; spaces fail with `Use kebab-case (e.g., "my-marketplace")`.
- Reserved, unless the marketplace comes from a `github` or `git` marketplace source under `github.com/anthropics/`:
  - Official: `claude-code-marketplace`, `claude-code-plugins`, `claude-plugins-official`, `anthropic-marketplace`, `anthropic-plugins`, `agent-skills`, `anthropic-agent-skills`, `life-sciences`, `knowledge-work-plugins`, `claude-for-legal`, `claude-for-financial-services`, `financial-services-plugins`, `first-party-plugins`, `claude-tag-plugins`
  - Community: `claude-community`, `claude-plugins-community`, `healthcare`
  - Plugin directory: `anthropic-plugin-directory`, `claude-plugin-directory`
- Always refused:
  - Names that impersonate an official marketplace, such as `official-claude-plugins` or `claude-plugins-v2`, and any name with a non-ASCII character
  - Another spelling of a reserved name (trailing dot, or a symbol other than `_` in place of `-`, so `claude.code.plugins` = `claude-code-plugins`). v2.1.280+
  - Names Claude Code uses for non-marketplace plugins: `inline` (`--plugin-dir`), `builtin`, `skills-dir`, `synced`, and also `claude-plugin-test`
  - JavaScript object member names: `constructor`, `hasOwnProperty`, `isPrototypeOf`, `propertyIsEnumerable`, `toLocaleString`, `toString`, `valueOf`. v2.1.296+
  - Names starting with `claudeai-` (reserved for marketplaces hosted on claude.ai)
  - `<owner>-<repo>`, the download folder of another registered GitHub marketplace (for example `acme-x-tools` while `acme/x-tools` is registered under a different name). v2.1.290+
- The exact official names **pass** `claude plugin validate` and are refused only at `marketplace add` with `The name '<name>' is reserved for official Anthropic marketplaces`. ([Problems that surface when you add or install](https://code.claude.com/docs/en/plugins/create-marketplace#problems-that-surface-when-you-add-or-install))
- Claude Desktop also rejects marketplace names `org`, `org-provisioned`, `unknown`, and names over 128 characters; validate warns about these. ([Validation messages](https://code.claude.com/docs/en/plugins/marketplace-reference#validation-messages))

### Renames

A plugin's `name` is what users have in `enabledPlugins` and `pluginConfigs`, so renaming an entry breaks existing installs unless you add `renames`. ([Migrate users with a renames map](https://code.claude.com/docs/en/plugins/host-marketplace#migrate-users-with-a-renames-map))

```json
{
  "name": "your-marketplace",
  "owner": { "name": "Your Org" },
  "plugins": [
    { "name": "code-formatter", "source": "./plugins/code-formatter" }
  ],
  "renames": {
    "formatter": "code-formatter",
    "legacy-linter": null
  }
}
```

- A renamed key is rewritten in the user's user, project, and local settings; a `null` target drops it. Managed settings aren't rewritten.
- Treat `renames` as append-only. On a second rename, add a new entry instead of editing the old one; Claude Code follows the chain from the oldest name.
- Validation rejects a chain that cycles or ends anywhere other than `null` or a name in `plugins`: `renames.<name>: chain does not resolve`.
- To only change the label users see, set `displayName` and keep `name`. ([Rename or remove a plugin](https://code.claude.com/docs/en/plugins/host-marketplace#rename-or-remove-a-plugin))
- There is no deprecation state. To retire a plugin, remove its entry, map its name to `null`, and optionally set `forceRemoveDeletedPlugins`. ([Work around what a marketplace can't do](https://code.claude.com/docs/en/plugins/host-marketplace#work-around-what-a-marketplace-cant-do))

## Plugin entries

Each object in `plugins` names one plugin and says where to fetch it. `name` and `source` are required. An entry also accepts every `plugin.json` field ([plugin-manifest.md](plugin-manifest.md)) **except** the directory listing fields `icon`, `documentationUrl`, `supportUrl`, `privacyPolicyUrl`, and `termsOfServiceUrl`, which validate reports as unknown in an entry. ([Plugin entries](https://code.claude.com/docs/en/plugins/marketplace-reference#plugin-entries), [Directory listing fields](https://code.claude.com/docs/en/plugins/manifest-reference#directory-listing-fields))

Entry fields, and manifest fields whose meaning changes in an entry:

| Field | Type | Required | Default / allowed | Notes |
|---|---|---|---|---|
| `name` | string | yes | Letters, digits, `.`, `_`, `-`; starts with a letter or digit | Install id before `@`. Duplicate names in one marketplace fail validation. See [Entry name vs manifest name](#entry-name-vs-manifest-name) |
| `source` | string or object | yes | Relative path, or object with `source` type | See [Plugin sources](#plugin-sources) |
| `description` | string | no | | Shown in `/plugin` listings and details |
| `version` | string | no | Any string (not checked against semver) | If `plugin.json` also sets `version`, `plugin.json` wins and validate warns. Set it in one place only, or omit it in both to track commits. Ignored for `command` sources |
| `category` | string | no | Free-form | For organizing the catalog |
| `tags` | array of strings | no | Free-form | For search |
| `strict` | boolean | no | `true` | Whether `plugin.json` is the authority for components. See [Strict mode](#strict-mode) |
| `displayName` | string | no | | UI label. Falls back to `plugin.json` `displayName`, then `name` |
| `defaultEnabled` | boolean | no | `true` | Whether the plugin starts enabled when the user hasn't set it in `enabledPlugins`. Overrides `plugin.json` |
| `dependencies` | array | no | `"name"`, `"name@marketplace"`, or `{ "name", "marketplace", "version" }` | Plugins that must be enabled for this one. ([Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies#declare-dependencies)) |
| `engines` | object | no | `{ "claude-code": "<semver range>" }` | Supported Claude Code versions. v2.1.323+. **Versions v2.0.15 through v2.1.75 reject the whole `marketplace.json`** when any entry has it; omit it from every entry to support them |
| `relevance` | object | no | `{ "topic", "signals" }` | When Claude Code suggests the plugin. See [relevance](#relevance) |
| `metadata` | object | no | Free-form | Your own fields. Claude Code doesn't read it |
| `headers` | object | no | Header name to value | HTTP headers for this entry's `archive` download; replaces a same-named header from the marketplace source. v2.1.238+. Has no effect on non-`archive` sources (validate warns) |
| `headersHelper` | string | no | Command | Prints this entry's archive-download headers as one JSON object, for expiring credentials. Requires `"strict": false` on the entry. v2.1.238+. ([Authenticate archive downloads](https://code.claude.com/docs/en/plugins/host-marketplace#authenticate-archive-downloads)) |

Display fields (`displayName`, `description`, `author`, `homepage`, `repository`, `license`, `keywords`): a value set on the entry wins over `plugin.json`; an unset one falls back to `plugin.json`. Before install, Claude Code can read `plugin.json` only for relative-path entries, so entries with any other source show only their own fields until installed. ([Display fields](https://code.claude.com/docs/en/plugins/marketplace-reference#display-fields))

### Entry name vs manifest name

| Name | Used for |
|---|---|
| Entry `name` (marketplace.json) | Install id `<entry-name>@<marketplace>`, the `enabledPlugins` key, the cache directory name, what `claude plugin list` shows |
| Manifest `name` (plugin.json) | Namespace prefix for the plugin's skills, commands, and agents; the name `claude plugin details` takes; what name-conflict checks compare |

A mismatch still loads, but installing by the manifest name fails with `Plugin "<manifest-name>" not found in marketplace "<marketplace>"`. Keep them the same. ([Keep the entry name and the manifest name the same](https://code.claude.com/docs/en/plugins/create-marketplace#keep-the-entry-name-and-the-manifest-name-the-same), [Entry name and manifest name](https://code.claude.com/docs/en/plugins/loading#entry-name-and-manifest-name))

Note on plugin name rules: the marketplace reference allows letters, digits, `.`, `_`, `-` for entry names, while the manifest reference says "use kebab-case" and forbids spaces, `@`, `:`, and path separators. Lowercase kebab-case satisfies both. Reserved plugin-name prefixes (`claude-`, `anthropic-`, ...) apply to entry names too; see [plugin-manifest.md](plugin-manifest.md).

### relevance

A `relevance` block makes Claude Code suggest the plugin (spinner tip, session-start notice, pinned in the `/plugin` Discover tab) when a session matches. It never installs anything, and users see suggestions only after an admin allowlists the marketplace in `pluginSuggestionMarketplaces`. ([Recommend plugins for your org](https://code.claude.com/docs/en/plugins/relevance#add-relevance-to-a-plugin-entry))

```json
{
  "name": "terraform-helpers",
  "source": "./plugins/terraform-helpers",
  "relevance": {
    "topic": "Terraform",
    "signals": { "cli": ["terraform"], "filesRead": ["**/*.tf"] }
  }
}
```

| Field | Type | Limit / notes |
|---|---|---|
| `topic` | string | Optional, max 64 chars. Fills "Working with *topic*?" |
| `signals.cwd` | array of globs | 10 x 256 chars. Only signal that matches at session start |
| `signals.cli` | array of strings | 10 x 64 chars. Exact match on the leading command name |
| `signals.hosts` | array of strings | 20 x 128 chars. Bare lowercase hostnames, no scheme, port, or path |
| `signals.filesRead` | array of globs | 10 x 256 chars |
| `signals.manifestDeps` | array of `{ "file", "pattern" }` regex pairs | 10 entries, 256 chars per value |

Claude Code suggests the plugin only if at least one signal is set. A recognized field over its limit invalidates the whole entry. ([Field reference](https://code.claude.com/docs/en/plugins/relevance#field-reference))

## How an entry combines with plugin.json

What the entry's fields do depends on whether the fetched plugin has its own `.claude-plugin/plugin.json`. ([How an entry combines with plugin.json](https://code.claude.com/docs/en/plugins/marketplace-reference#how-an-entry-combines-with-pluginjson))

- **No `plugin.json`**: the entry is the manifest, whatever `strict` says. Entry `mcpServers`, `lspServers`, `userConfig`, and `channels` apply.
- **`plugin.json` present**: `plugin.json` is the manifest. Entry `mcpServers`, `lspServers`, `userConfig`, and `channels` are **ignored**; declare them in `plugin.json`. `strict` decides what happens to the entry's six component fields: `commands`, `agents`, `skills`, `hooks`, `outputStyles`, `themes`.

### Strict mode

`strict` never requires a `plugin.json`. It only governs entry component fields when a `plugin.json` exists. ([Strict mode](https://code.claude.com/docs/en/plugins/marketplace-reference#strict-mode))

| `strict` | `plugin.json` | Entry component fields | Result |
|---|---|---|---|
| any | absent | any | The entry is the manifest |
| `true` (default) | present | any | `plugin.json` is the authority. Entry `commands`, `agents`, `skills`, `outputStyles`, `themes` are appended. Entry `hooks` matchers **replace** the manifest's for the same event; events only the manifest declares keep theirs |
| `false` | present | none | `plugin.json` is the manifest |
| `false` | present | one or more | Plugin fails to load: `Plugin <name> has conflicting manifests: both plugin.json and marketplace entry specify components` |

Other combination rules ([How entry fields combine with plugin.json](https://code.claude.com/docs/en/plugins/manifest-reference#how-entry-fields-combine-with-pluginjson), [Metadata precedence](https://code.claude.com/docs/en/plugins/manifest-reference#metadata-precedence)):

- `defaultEnabled` and display fields: entry wins, regardless of `strict`.
- `version`: `plugin.json` wins, regardless of `strict`.
- When an entry whose `source` is the marketplace root lists specific `skills` subdirectories, only those load and the default `skills/` directory isn't scanned. (A `skills` key in `plugin.json` adds to the default instead.)

### Hooks in an entry

Write entry `hooks` as an **inline object** mapping event names to matcher arrays, with no `"hooks"` wrapper. A file path or an array produces a load error such as `not yet supported in a marketplace entry`, shown in the `/plugin` Errors tab. `claude plugin validate` still passes it. Put file-based hooks in the plugin's `hooks/hooks.json` or `plugin.json`. ([Hooks in an entry](https://code.claude.com/docs/en/plugins/marketplace-reference#hooks-in-an-entry)) For the hooks format itself, see [hooks-schema.md](hooks-schema.md).

### When to put components in the entry

Prefer a `plugin.json` inside the plugin and keep the entry to catalog fields (`name`, `source`, `description`, `category`, `tags`). Put component fields in the entry only when the plugin has no `plugin.json`, for example when the marketplace serves a plugin whose repo you don't control. The table above explains why: with a `plugin.json`, entry MCP/LSP config is ignored and `strict: false` plus components fails to load.

## Plugin sources

An entry's `source` is either a relative path string or an object whose own `source` key names the type. ([Plugin sources](https://code.claude.com/docs/en/plugins/marketplace-reference#plugin-sources))

| Type | Fields | Use when |
|---|---|---|
| Relative path (string) | the string | The plugin is inside the marketplace repo. Must start with `./`; `"."` or `"./"` is the root |
| `github` | `repo`, `ref`, `sha` | The plugin is its own GitHub repo (`owner/repo`) |
| `url` | `url`, `ref`, `sha` | Any git repo by URL: `https://`, `http://`, `file://`, `git@`. No `owner/repo` shorthand; `.git` suffix not required |
| `git-subdir` | `url`, `path`, `ref`, `sha` | One subdirectory of another repo (monorepo). `url` takes a git URL or GitHub `owner/repo`. Sparse checkout, partial clone where the host supports it |
| `npm` | `package`, `version`, `registry` | An npm package or `https` tarball. Install scripts never run |
| `archive` | `url`, `sha256` | A zip over `https://` |
| `command` | `command`, `timeout`, `mode` | A tool on the user's machine prints the plugin directory |

Shared git fields (`github`, `url`, `git-subdir`):

- `ref`: branch or tag. Defaults to the repo's default branch.
- `sha`: full 40-character lowercase commit SHA. When both are set, Claude Code checks out `sha`.
- `github` has **no** `path` field. For a subdirectory of a repo, use `git-subdir` (or a relative path if it's the marketplace's own repo).

```json
{
  "plugins": [
    { "name": "formatter", "source": { "source": "github", "repo": "your-org/formatter", "ref": "v2.0.0", "sha": "a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0" } },
    { "name": "linter", "source": { "source": "url", "url": "https://gitlab.example.com/your-group/linter.git", "ref": "main" } },
    { "name": "deployer", "source": { "source": "git-subdir", "url": "https://github.com/your-org/monorepo.git", "path": "tools/deployer" } }
  ]
}
```

### Relative path plugin source

([Relative path plugin source](https://code.claude.com/docs/en/plugins/marketplace-reference#relative-path-plugin-source), [Write relative paths from the marketplace root](https://code.claude.com/docs/en/plugins/create-marketplace#write-relative-paths-from-the-marketplace-root))

- Resolves from the marketplace root: `./plugins/formatter` is `<root>/plugins/formatter`.
- Must start with `./` (error `Invalid string: must start with "./"`; before v2.1.285 this printed `Invalid input`).
- `..` fails validation (`Path contains ".."`). Don't point at a sibling directory outside the marketplace; copy or move the plugin under the root instead.
- Use forward slashes. On macOS and Linux a backslash after the leading `./` is refused.
- A path to a missing directory passes validation and fails at install with `Source path does not exist: <path>`.
- Works only when Claude Code has the marketplace's files: marketplaces added as `github`, `git`, `file`, or `directory`. A marketplace added as a bare `marketplace.json` URL can't resolve relative paths (install fails with `its marketplace entry path does not stay inside the marketplace directory`); give those entries object sources. Relative paths are rejected in `settings` marketplace sources. ([Avoid relative-path entries in a URL-hosted marketplace](https://code.claude.com/docs/en/plugins/host-marketplace#avoid-relative-path-entries-in-a-url-hosted-marketplace))

#### Bare names under pluginRoot

With `"metadata": { "pluginRoot": "./plugins" }`, `"source": "formatter"` resolves to `./plugins/formatter`. Limits: `pluginRoot` must be a relative path inside the marketplace; it has no effect on sources that already start with `./`; a source containing `/` (such as `team-a/formatter`) is not a bare name and still needs `./`. ([Bare names under pluginRoot](https://code.claude.com/docs/en/plugins/marketplace-reference#bare-names-under-pluginroot))

### npm plugin source

([npm plugin source](https://code.claude.com/docs/en/plugins/marketplace-reference#npm-plugin-source))

```json
{ "name": "formatter", "source": { "source": "npm", "package": "@your-scope/formatter", "version": "^2.0.0", "registry": "https://npm.example.com" } }
```

- `package`: registry name (optionally with `@version` appended) or an `https` tarball link. Refused: git addresses, folder or `file:` paths, `npm:` aliases, tarball links on github.com, gist.github.com, gitlab.com (except `gitlab.com/api/v4/` registry links), bitbucket.org, git.sr.ht, and `http` tarballs other than the user's default registry.
- `version`: version, semver range, or dist-tag; omit for `latest`.
- `registry`: must be `https` unless it's the user's own default registry.
- Dependencies aren't installed during the fetch. If the package ships a supported lockfile, Claude Code installs its Node.js dependencies in a separate step with scripts disabled.

### archive plugin source

([archive plugin source](https://code.claude.com/docs/en/plugins/marketplace-reference#archive-plugin-source), [Stay within the download limits](https://code.claude.com/docs/en/plugins/host-marketplace#stay-within-the-download-limits-for-hosted-files))

```json
{ "name": "formatter", "source": { "source": "archive", "url": "https://artifacts.example.com/formatter-2.0.0.zip", "sha256": "6bfa50e3d2e00c052b46abe51fff89346ac803e45771f76dcf6df1ab74cca5e1" } }
```

- `url` must be `https://` and can't point at loopback, link-local, or cloud-metadata hosts. Plugin root at the top of the zip or one directory down.
- `sha256`: 64 hex chars; a mismatched download is refused. Set it.
- Limits: 256 MiB download, 120 s response, at most 5 redirects (all `https://`); extracted: 100,000 entries, 512 MiB per file, 1 GiB total, 50x compression ratio.
- Authenticated downloads use entry `headers` / `headersHelper` (v2.1.238+; `headersHelper` needs `"strict": false`). Users are shown the `headersHelper` command and accept it on single-plugin installs and updates from the `/plugin` plugin view, `claude plugin install`/`update`, or the VS Code Manage plugins dialog; bulk installs, dependency installs, and auto-update refuse it.  ([How users accept a headersHelper command](https://code.claude.com/docs/en/plugins/host-marketplace#how-users-accept-a-headershelper-command))

### command plugin source

([command plugin source](https://code.claude.com/docs/en/plugins/marketplace-reference#command-plugin-source), [Copy mode and link mode](https://code.claude.com/docs/en/plugins/marketplace-reference#copy-mode-and-link-mode))

```json
{ "name": "formatter", "source": { "source": "command", "command": "my-tool claude-plugin-path", "timeout": 120 } }
```

- `command`: shell command (run via `sh`, or `cmd.exe` on Windows, from the user's home directory) that prints the plugin directory's absolute path as one line and exits 0. Printable ASCII, at most 500 chars, no run of four or more spaces.
- `timeout`: whole seconds, 1 to 600. Default 60.
- `mode`: `copy` (default; copied into the cache, version is a hash of the files, max 256 MiB / 20,000 entries) or `link` (loaded in place through links; keep the directory in place, print a new path to signal new content, include `node_modules`, not supported on Windows).
- Runs at install and update, and again once per session. The entry `version` is ignored; the version is derived from the command's output.
- Users are asked to accept the command on single-plugin installs and updates, except that on v2.1.339+ a typed `/plugin install <plugin>@<marketplace>` (for a marketplace declared in user settings, a `--settings` file, or managed settings) or an install from a git address runs it without a prompt and shows it afterward ([How users accept a headersHelper command](https://code.claude.com/docs/en/plugins/host-marketplace#how-users-accept-a-headershelper-command)). Admins can turn command sources off with `disableCommandPluginSources`.

## Marketplace sources (where users add the marketplace from)

A marketplace source says where Claude Code fetches `marketplace.json` itself. `claude plugin marketplace add <source>` builds one from what the user types; settings keys take it as an object. ([Marketplace sources](https://code.claude.com/docs/en/plugins/marketplace-reference#marketplace-sources), [plugin marketplace add](https://code.claude.com/docs/en/plugins/cli-reference#plugin-marketplace-add))

| User types | Source type | Relative-path entries work? |
|---|---|---|
| `owner/repo`, `owner/repo#ref`, `owner/repo@ref` | `github` | yes |
| `user@host:path[.git][#ref]`, an `https://` URL ending in `.git` or containing `/_git/`, or a github.com / gitlab.com repo URL | `git` | yes |
| Any other `http(s)://` URL | `url` (fetches only `marketplace.json`) | no |
| `./path`, `../path`, `/path`, `~/path` to a directory | `directory` (read in place) | yes |
| The same path forms to a `.json` file | `file` (read in place) | yes |

The type names mean different things in the two places: as a **plugin** source, `url` is a git repo and `github` has `repo`/`ref`/`sha`; as a **marketplace** source, `url` is a direct link to `marketplace.json`, `github` and `git` take `ref`, `path` (location of the marketplace file, default `.claude-plugin/marketplace.json`), and `sparsePaths`. `git-subdir`, `archive`, and `command` exist only as plugin sources.

Registering marketplaces through settings (`extraKnownMarketplaces`), allowlists and blocklists (`strictKnownMarketplaces`, `blockedMarketplaces`), and auto-update are covered in [../best-practices/distribution.md](../best-practices/distribution.md). `marketplace.json` has no field that turns on auto-update, installs a plugin, carries git credentials, or targets a subset of users. ([Work around what a marketplace can't do](https://code.claude.com/docs/en/plugins/host-marketplace#work-around-what-a-marketplace-cant-do))

## Validation

Run the official validator on the marketplace root (or on the file itself, named `marketplace.json`):

```bash
claude plugin validate ./my-marketplace
claude plugin validate ./my-marketplace --strict   # warnings fail the run
claude plugin validate ./my-marketplace --json     # one JSON report, v2.1.259+
```

Exit codes: `0` passed (with or without warnings), `1` failed (or a warning under `--strict`), `2` the validator itself failed. ([plugin validate](https://code.claude.com/docs/en/plugins/cli-reference#plugin-validate), [Output and exit codes](https://code.claude.com/docs/en/plugins/cli-reference#output-and-exit-codes))

What a marketplace run covers ([Problems that validation reports](https://code.claude.com/docs/en/plugins/create-marketplace#problems-that-validation-reports), [Validate a directory](https://code.claude.com/docs/en/plugins/cli-reference#validate-a-directory)):

- JSON syntax, required fields, name rules, `..` in relative sources, unknown keys (as warnings).
- The `plugin.json` of each relative-path plugin, reported as `plugins[N] plugin.json → <field>: <message>`.
- When the directory holds both `marketplace.json` and `plugin.json` (single-plugin repo), both are validated. v2.1.289+.
- It does **not** open the skill, agent, or command files of listed plugins, or their MCP server files. Run `claude plugin validate <plugin-dir>` on each plugin too.

Failures validation doesn't catch ([Failures that validation doesn't catch](https://code.claude.com/docs/en/plugins/marketplace-reference#failures-that-validation-doesnt-catch)):

- Entry `hooks` written as a path or array (fails at load).
- Remote source fetch errors: wrong `repo`, `path`, or URL (fail at install).
- A relative source pointing at a missing directory (fails at install).
- Exact official reserved names (refused at `marketplace add`).

Common messages ([Validation messages](https://code.claude.com/docs/en/plugins/marketplace-reference#validation-messages)):

| Message | Level | Fix |
|---|---|---|
| `Marketplace must have a name` | Error | Set `name` |
| `Marketplace name cannot contain spaces. Use kebab-case (e.g., "my-marketplace")` | Error | Rename |
| `Marketplace name impersonates an official Anthropic/Claude marketplace` | Error | Pick a name without official-looking words |
| `Author name cannot be empty` | Error | Set `owner.name` |
| `Plugin name "x" is reserved: it passes as one of Anthropic's own` | Error | Rename the entry (see plugin name rules in [plugin-manifest.md](plugin-manifest.md)) |
| `Duplicate plugin name "x" found in marketplace` | Error | Make entry names unique |
| `plugins.i.source: Invalid input` | Error | Source matches no type: unknown type, or a required field missing (such as `github` without `repo`) ([Invalid input on a source](https://code.claude.com/docs/en/plugins/marketplace-reference#invalid-input-on-a-source)) |
| `plugins.i.source: Invalid string: must start with "./"` | Error | Prefix the path with `./` |
| `plugins[i].source: Path contains "..": <path>` | Error | Move the plugin under the marketplace root |
| `Plugin "x" sets headersHelper but is not "strict": false` | Error | Add `"strict": false` |
| `chain does not resolve (...)` | Error | Fix `renames` so each chain ends at a listed name or `null` |
| `Must be a version range such as ">=2.1.0"; got "<value>"...` | Error | Fix `engines.claude-code` |
| `Unknown field 'x'. Claude Code ignores it at load time.` | Warning | Remove or correct the key (also fires for directory listing fields in an entry) |
| `No marketplace description provided...` | Warning | Add top-level `description` |
| `Entry declares version "x" but <path>/plugin.json says "y". At install time, plugin.json wins` | Warning | Set `version` in `plugin.json` only |
| `Plugin "x" sets headers/headersHelper, which only apply to "archive" sources...` | Warning | Remove them or switch to an `archive` source |
| `Marketplace has no plugins defined` | Warning | Add an entry |

`/plugin-development:validate` runs `claude plugin validate` first and adds checks on top; it doesn't replace it.

## Test the marketplace locally

The docs' loop, all from the shell ([Create a marketplace](https://code.claude.com/docs/en/plugins/create-marketplace#create-a-marketplace)):

```bash
mkdir -p my-marketplace/.claude-plugin my-marketplace/plugins
cp -r my-first-plugin my-marketplace/plugins/
claude plugin validate ./my-marketplace/plugins/my-first-plugin
# write my-marketplace/.claude-plugin/marketplace.json
claude plugin validate ./my-marketplace
claude plugin marketplace add ./my-marketplace
claude plugin install my-first-plugin@my-marketplace
claude plugin list
```

Relative-path plugins in a marketplace added from a local path load **in place**: edits apply at the next session start or after `/reload-plugins`, with no reinstall and no version bump. ([Test an edit to a plugin](https://code.claude.com/docs/en/plugins/create-marketplace#test-an-edit-to-a-plugin), [In-place and copied plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins)) To start over, `claude plugin marketplace remove my-marketplace` removes it and uninstalls its plugins. For plugin-only iteration without a marketplace (`--plugin-dir`), see [../examples/testing-workflow.md](../examples/testing-workflow.md).

## Sources

- [Marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference)
- [Create a marketplace](https://code.claude.com/docs/en/plugins/create-marketplace)
- [Host and maintain a marketplace](https://code.claude.com/docs/en/plugins/host-marketplace)
- [Plugin manifest reference: Marketplace entries and the manifest](https://code.claude.com/docs/en/plugins/manifest-reference#marketplace-entries-and-the-manifest)
- [Plugin commands reference](https://code.claude.com/docs/en/plugins/cli-reference)
- [Plugin loading reference](https://code.claude.com/docs/en/plugins/loading)
- [Publish and distribute a plugin](https://code.claude.com/docs/en/plugins/publish)
- [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- [Recommend plugins for your org](https://code.claude.com/docs/en/plugins/relevance)
