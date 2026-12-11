# Distributing Plugins

How a finished plugin reaches other people: release checks, install commands, scopes, how Claude Code loads and caches a plugin, versions and updates, team and organization rollout, and trust.

Related files:

- `marketplace.json` fields, source types, strict mode, reserved names: [../schemas/marketplace-schema.md](../schemas/marketplace-schema.md)
- `plugin.json` fields (`version`, `defaultEnabled`, `dependencies`, `engines`, `userConfig`) and path variables: [../schemas/plugin-manifest.md](../schemas/plugin-manifest.md)
- Local edit-reload-validate loop (`--plugin-dir`, `/reload-plugins`, `claude plugin validate`): [../examples/testing-workflow.md](../examples/testing-workflow.md)

Commands shown as `claude plugin ...` run in a shell. Commands shown as `/plugin ...` run inside an interactive Claude Code session. Typing `/plugin` at a shell prompt fails with `zsh: no such file or directory: /plugin` ([troubleshooting](https://code.claude.com/docs/en/plugins/troubleshooting#zsh-no-such-file-or-directory-plugin)).

---

## 1. Choose a distribution route

| Route | Who can install | What you need | Updates reach users |
| :- | :- | :- | :- |
| No marketplace | People you send the folder or a `.zip` to | The plugin folder | No. They load the copy you sent |
| Your own marketplace | Anyone who can read the repository or host (private repo = private marketplace) | A `.claude-plugin/marketplace.json` that lists the plugin | On `claude plugin update`, or by auto-update, which is off by default for your marketplace |
| Anthropic's directory | People who add it on claude.ai or in Cowork. It reaches their Claude Code sessions as `<name>@synced` | A GitHub repository and a paid claude.ai plan to submit from | Yes, after the pushed version is published |

Source: [publish#choose-how-to-distribute](https://code.claude.com/docs/en/plugins/publish#choose-how-to-distribute)

Without a marketplace, recipients load the plugin in one of these ways ([publish#share-a-plugin-without-a-marketplace](https://code.claude.com/docs/en/plugins/publish#share-a-plugin-without-a-marketplace)):

- **One session**: `claude --plugin-dir ./deploy-helper` (a folder, a clone, or the `.zip` itself), or `claude --plugin-url <zip-url>`
- **Every session**: move the plugin folder, with its `.claude-plugin/plugin.json`, under `~/.claude/skills/`. It loads as `<name>@skills-dir` unless managed settings block skills-directory plugins

Anthropic's official marketplace, `claude-plugins-official`, doesn't accept submissions through the directory portal. The portal at claude.ai/directory/manage applies extra rules that `claude plugin validate` doesn't check ([publish#submit-to-anthropics-directory](https://code.claude.com/docs/en/plugins/publish#submit-to-anthropics-directory)).

---

## 2. Pre-release checklist

Run these checks before the first release and before each later one ([publish#prepare-your-plugin-for-release](https://code.claude.com/docs/en/plugins/publish#prepare-your-plugin-for-release)):

1. **Permanent name.** Users install, enable, and configure by `name@marketplace`, so a renamed plugin is a different plugin to every existing install. Use kebab-case, because `claude plugin validate` warns on other forms. To change the label users see, set `displayName`.
2. **Versioning choice.** Either bump `version` on every release, or omit it in a git-hosted marketplace so the commit SHA is the version. See [section 6](#6-versions-and-updates).
3. **Validate.** `claude plugin validate --strict ./your-plugin`. In CI keep `--strict`, which fails on warnings such as an unknown field or a missing `version`. Drop `--strict` if you chose to omit `version`.
4. **Install from a local marketplace.** `claude plugin marketplace add ./path-to-marketplace`, install the plugin, start a session, and confirm it loads.
5. **Metadata.** Set `description`, `author`, `homepage`, and `repository` in `plugin.json`, and add a `README.md` at the plugin root. `homepage` must parse as a URL.
6. **Evals.** If you have an eval suite, run `claude plugin eval`. See [section 10](#10-measure-cost-and-test-behavior).

`claude plugin validate` reads only files inside the directory you name. From a marketplace root it checks `marketplace.json` and each relative-path plugin's `plugin.json`, but it doesn't open the skill, agent, or command files of the listed plugins. Validate each plugin directory as well ([cli-reference#validate-a-directory](https://code.claude.com/docs/en/plugins/cli-reference#validate-a-directory)). Some problems appear only at add or install time, such as an official marketplace name, a wrong remote `repo` or `path`, or a relative `source` directory that doesn't exist ([create-marketplace#problems-that-surface-when-you-add-or-install](https://code.claude.com/docs/en/plugins/create-marketplace#problems-that-surface-when-you-add-or-install)).

---

## 3. Publish through your own marketplace

Pushing a `.claude-plugin/marketplace.json` to a repository publishes the plugin. There is no submission form ([publish#publish-through-your-own-marketplace](https://code.claude.com/docs/en/plugins/publish#publish-through-your-own-marketplace)).

### Single-plugin repository

Put the marketplace file beside `plugin.json` in `.claude-plugin/`, with one entry whose `source` is `"./"`, the repository root. Give the entry the same `name` as `plugin.json`:

```json
{
  "name": "your-marketplace",
  "owner": { "name": "Your Name" },
  "plugins": [
    { "name": "deploy-helper", "source": "./" }
  ]
}
```

- Pick a marketplace `name` other authors are unlikely to use. A user can't register two marketplaces with the same name ([marketplace-reference#marketplace-file](https://code.claude.com/docs/en/plugins/marketplace-reference#marketplace-file)).
- Run `claude plugin validate .` before you push. When the directory has both `marketplace.json` and `plugin.json`, the validator checks both (v2.1.289+) ([cli-reference#validate-a-directory](https://code.claude.com/docs/en/plugins/cli-reference#validate-a-directory)).
- Several plugins in one repository: see [../schemas/marketplace-schema.md](../schemas/marketplace-schema.md) and [create-marketplace](https://code.claude.com/docs/en/plugins/create-marketplace#create-a-marketplace).

### Where to host

| Host | Users run | Users need |
| :- | :- | :- |
| GitHub | `claude plugin marketplace add your-org/your-marketplace` | `git`, plus access for a private repo |
| GitLab, Bitbucket, GHES, other git | `claude plugin marketplace add https://gitlab.example.com/team/plugins.git` (full URL; `owner/repo` always means github.com) | `git`, plus access to the host |
| Hosted `marketplace.json` URL | `claude plugin marketplace add https://plugins.example.com/marketplace.json` | HTTPS access only |
| Shared filesystem | `claude plugin marketplace add /Volumes/shared/claude-plugins` | Read access to the path |

Append `#<ref>` to pin a branch or tag, as in `your-org/your-marketplace#stable` ([host-marketplace#host-your-marketplace](https://code.claude.com/docs/en/plugins/host-marketplace#host-your-marketplace)).

Host constraints that affect how you write the catalog:

- **URL-hosted catalogs** download only `marketplace.json`, so relative-path entries such as `./plugins/formatter` fail at install. Give every entry a self-contained source (for example `github` or `archive`), or host the catalog in a git repository ([host-marketplace#avoid-relative-path-entries-in-a-url-hosted-marketplace](https://code.claude.com/docs/en/plugins/host-marketplace#avoid-relative-path-entries-in-a-url-hosted-marketplace)).
- **Git LFS** content is never downloaded. LFS-tracked plugin files arrive as pointer files ([host-marketplace#keep-plugin-files-out-of-git-lfs](https://code.claude.com/docs/en/plugins/host-marketplace#keep-plugin-files-out-of-git-lfs)).
- **Download limits**: a `url` catalog is limited to 5 MiB, and an `archive` zip to 256 MiB, with further extraction limits ([host-marketplace#stay-within-the-download-limits-for-hosted-files](https://code.claude.com/docs/en/plugins/host-marketplace#stay-within-the-download-limits-for-hosted-files)).
- **claude.ai organization sync** (Team or Enterprise) needs a private or internal repo on github.com or gitlab.com, accepts only some source types, and rejects a plugin with a top-level `bin/` directory. Keep executables in another folder, such as `scripts/`, if you target that route ([host-marketplace#distribute-through-organization-settings](https://code.claude.com/docs/en/plugins/host-marketplace#distribute-through-organization-settings)).

### What to tell users

| Form | Command | Minimum version |
| :- | :- | :- |
| Shell, two steps | `claude plugin marketplace add your-org/your-marketplace`, then `claude plugin install deploy-helper@your-marketplace` | none stated |
| Shell, one step | `claude plugin install deploy-helper --marketplace your-org/your-marketplace` | v2.1.292 |
| Session, one step | `/plugin install deploy-helper --marketplace your-org/your-marketplace` (no spaces in the source) | v2.1.275 |
| Session, known marketplace | `/plugin install deploy-helper@your-marketplace` installs at user scope without a confirmation step | v2.1.339 (earlier versions open the details pane) |

Sources: [publish#tell-users-how-to-install](https://code.claude.com/docs/en/plugins/publish#tell-users-how-to-install), [install#add-a-marketplace-and-install-in-one-command](https://code.claude.com/docs/en/plugins/install#add-a-marketplace-and-install-in-one-command), [install#install-a-plugin](https://code.claude.com/docs/en/plugins/install#install-a-plugin)

- The install id is `<entry name>@<marketplace top-level name>` ([host-marketplace#host-your-marketplace](https://code.claude.com/docs/en/plugins/host-marketplace#host-your-marketplace)).
- `--marketplace` from the shell declares a new marketplace in user settings, even with `--scope project` ([install#add-and-install-from-your-shell](https://code.claude.com/docs/en/plugins/install#add-and-install-from-your-shell)).
- Local paths must start with `./` or `../`, because a bare `name/name` is read as a GitHub repository ([install#add-a-marketplace](https://code.claude.com/docs/en/plugins/install#add-a-marketplace)).
- On a machine where nobody has opened an interactive session, the official marketplace isn't registered. Setup scripts that install from it first run `claude plugin marketplace add anthropics/claude-plugins-official` ([install#install-from-your-shell](https://code.claude.com/docs/en/plugins/install#install-from-your-shell)).
- Put the install line in the plugin's README. `claude plugin validate` (v2.1.295+) prints an `Advice` block, which doesn't change the verdict, when the README has no line such as `/plugin install <name>@<marketplace>` or `/plugin install <name> --marketplace <source>` ([cli-reference#advice-on-the-readme](https://code.claude.com/docs/en/plugins/cli-reference#advice-on-the-readme)).
- If you ship a CLI or SDK, have its installer run or print the two shell commands. Only plugins in a marketplace with an official Anthropic name can use `<claude-code-hint />` install prompts ([publish#ship-a-plugin-with-your-own-tool](https://code.claude.com/docs/en/plugins/publish#ship-a-plugin-with-your-own-tool), [cli-hints](https://code.claude.com/docs/en/plugins/cli-hints#emit-the-hint)).

---

## 4. Plugin ids, scopes, and enable state

### Plugin ids

| Id ends in | Origin | On or off |
| :- | :- | :- |
| `@<marketplace>` | Installed from a marketplace | `enabledPlugins` entry in a settings file |
| `@inline` | `--plugin-dir`, `--plugin-url`, `CLAUDE_CODE_PLUGIN_DIRS`, or the Agent SDK `plugins` option; session only | On unless the manifest sets `defaultEnabled: false` or settings set `"<name>@inline": false` |
| `@skills-dir` | A folder with `.claude-plugin/plugin.json` under `~/.claude/skills/` or the project's `.claude/skills/` | The manifest's `defaultEnabled`, unless settings set the id |
| `@synced` | Turned on for the user's claude.ai account | On unless disabled. A plugin the organization requires can't be disabled |

For `@<marketplace>` the `<name>` is the **entry** name in `marketplace.json`. It is the install and enable key, the cache directory name, and what `claude plugin list` shows. The **manifest** `name` is what skills and agents are namespaced under, and what name conflicts compare. Keep them identical. The origin names `inline`, `skills-dir`, and `synced` are reserved marketplace names. Claude Code doesn't scan a project's `.claude/plugins/` directory.

Source: [loading#find-where-a-plugin-came-from](https://code.claude.com/docs/en/plugins/loading#find-where-a-plugin-came-from), [loading#plugins-shared-through-a-repository](https://code.claude.com/docs/en/plugins/loading#plugins-shared-through-a-repository)

### Install scopes

| Scope | `enabledPlugins` written to | Who gets it |
| :- | :- | :- |
| `user` (default for `install`, `uninstall`, `marketplace add`, `prune`) | `~/.claude/settings.json` | You, every project on this machine |
| `project` | `.claude/settings.json` (committed) | Everyone in the repo, but each person still installs. See [section 9](#9-team-and-organization-rollout) |
| `local` | `.claude/settings.local.json` | You, this repo only |
| `managed` | Managed settings | Every user the policy covers. You can't install to it. `claude plugin update --scope managed` works |

Sources: [install#choose-an-install-scope](https://code.claude.com/docs/en/plugins/install#choose-an-install-scope), [cli-reference#claude-plugin-commands](https://code.claude.com/docs/en/plugins/cli-reference#claude-plugin-commands)

`enabledPlugins` merges key by key. From lowest to highest precedence: `--add-dir` directory settings, `user`, `project`, `local`, `--settings` flag, `managed`. Managed `true` force-enables. Managed `false` blocks the plugin at every scope and hides it from the listing. To opt out of a project-enabled plugin, a user sets the id to `false` in `.claude/settings.local.json`, because a `false` in user settings loses to the project's `true` ([loading#find-where-a-plugin-is-enabled](https://code.claude.com/docs/en/plugins/loading#find-where-a-plugin-is-enabled)).

`enable` and `disable` without `--scope` act on the most specific scope whose settings already list the plugin (local, then project, then user). `update` without `--scope` auto-detects in the order local, project, user, managed. Before v2.1.281 it defaulted to `user` ([cli-reference#which-scope-the-command-updates](https://code.claude.com/docs/en/plugins/cli-reference#which-scope-the-command-updates)).

### `defaultEnabled`

A plugin whose manifest or marketplace entry sets `defaultEnabled: false` installs but stays off until the user runs `claude plugin enable <name>` or enables it in `/plugin`. The entry value overrides `plugin.json`. Once a user's `enabledPlugins` entry is written, it persists across updates, so changing `defaultEnabled` in a later release doesn't affect existing users. A dependency of a plugin that starts enabled also starts enabled, even if the dependency sets `false` ([manifest-reference#defaultenabled](https://code.claude.com/docs/en/plugins/manifest-reference#defaultenabled), [install#choose-an-install-scope](https://code.claude.com/docs/en/plugins/install#choose-an-install-scope)).

### Surfaces without `/plugin`

- `claude -p` and other non-interactive runs: `/plugin` isn't available, but installed plugins load. Manage them with `claude plugin ...` ([install#jetbrains-non-interactive-runs-and-the-agent-sdk](https://code.claude.com/docs/en/plugins/install#jetbrains-non-interactive-runs-and-the-agent-sdk)).
- Agent SDK: use the SDK's `plugins` option, the equivalent of `--plugin-dir` ([cli-reference#flags-that-load-a-plugin-for-one-session](https://code.claude.com/docs/en/plugins/cli-reference#flags-that-load-a-plugin-for-one-session)).
- Cloud sessions don't get plugins installed on your computer at user or local scope. Add them to the claude.ai account instead ([install#install-a-plugin](https://code.claude.com/docs/en/plugins/install#install-a-plugin)).
- The terminal, the desktop app's local sessions, and the VS Code extension on one computer share settings files, so a user-scope install in one is available in the others ([install#choose-an-install-scope](https://code.claude.com/docs/en/plugins/install#choose-an-install-scope)).

---

## 5. Command reference (distribution subset)

All `claude plugin` subcommands exit `0` on success and `1` on failure. `validate` adds `2` for an unexpected error. `claude plugins` is an alias. Run `claude plugin <subcommand> --help` for the full option list ([cli-reference#claude-plugin-commands](https://code.claude.com/docs/en/plugins/cli-reference#claude-plugin-commands)).

| Shell command | Key flags and behavior | Session form |
| :- | :- | :- |
| `claude plugin install <plugin>` (`i`) | `-s/--scope` (default `user`), `--config key=value` (repeatable), `-y/--yes`, `--accept-command <sha256>` (v2.1.271+), `--json` (v2.1.268+), `--marketplace <source>` (v2.1.292+). Already installed at that scope: exit `0` | `/plugin install` |
| `claude plugin uninstall <plugin>` (`remove`, `rm`) | `-s` (default `user`), `--keep-data`, `--prune`, `-y`. From the last scope it also deletes saved options, secrets, and `~/.claude/plugins/data/<id>/` | `/plugin uninstall` |
| `claude plugin enable` / `disable [plugin]` | `-s` auto-detected, `--json`; `disable -a/--all`. Already in that state: exit `1` with `failureCode: "already_in_goal_state"` | `/plugin enable`, `/plugin disable` |
| `claude plugin update <plugin>` | `-s` auto-detected, `-y`, `--accept-command`, `--json`. Nothing newer: `<name> is already at the latest version (<v>).`, exit `0` | none |
| `claude plugin list` | `--json`, `--available` (with `--json`), `--data-size [plugin]` (v2.1.285+). Put `--plugin-dir` before `plugin list` to include a session-only plugin | `/plugin list` |
| `claude plugin details <name>` | Component inventory and projected token cost | none |
| `claude plugin configure <name@mkt>` | Shows or saves `userConfig` values; `--values-stdin`, `--json` (v2.1.285+) | `/plugin configure` |
| `claude plugin prune` (`autoremove`) | Removes auto-installed dependencies nothing needs; `-s`, `--dry-run`, `-y` | none |
| `claude plugin tag [path]` | Creates `<name>--v<version>`; `--push`, `--dry-run`, `-f`, `-m`, `--remote` | `/plugin tag` |
| `claude plugin validate <path>` | `--strict`, `--json` (v2.1.259+) | `/plugin validate` |
| `claude plugin marketplace add <source>` | `--scope` (default `user`), `--sparse <paths...>` (github/git), `--claudeai` (v2.1.273+), `--json` (v2.1.287+) | `/plugin marketplace add` |
| `claude plugin marketplace update [name]` | Refreshes the catalog. With no name it refreshes every listing but leaves installed plugins at their versions | `/plugin marketplace update` |
| `claude plugin marketplace remove <name>` (`rm`) | `--scope`, or every scope if omitted. From the last scope it **uninstalls every plugin from that marketplace** and deletes their options, secrets, and data | `/plugin marketplace remove` |

Sources: [cli-reference](https://code.claude.com/docs/en/plugins/cli-reference#claude-plugin-commands), [cli-reference#plugin-in-a-session](https://code.claude.com/docs/en/plugins/cli-reference#plugin-in-a-session), [cli-reference#what-an-uninstall-deletes-and-keeps](https://code.claude.com/docs/en/plugins/cli-reference#what-an-uninstall-deletes-and-keeps), [cli-reference#plugin-marketplace-remove](https://code.claude.com/docs/en/plugins/cli-reference#plugin-marketplace-remove)

- `/plugin` (aliases `/plugins`, `/marketplace`) runs only in an interactive terminal session. `init`, `update`, `details`, `restore-set-aside`, `prune`, `eval`, `eval init`, and `test` have no session form.
- `/reload-plugins [--force]` applies plugins installed, updated, enabled, disabled, or edited on disk since the session started. When a reload would add or remove plugin MCP tools and invalidate the prompt cache, it waits for `--force`. Closing the `/plugin` panel with pending changes runs it for you ([cli-reference#reload-plugins](https://code.claude.com/docs/en/plugins/cli-reference#reload-plugins)).
- `/plugin install <git address>` (v2.1.337+) installs straight from a repository at user scope with no confirmation step ([install#install-from-a-git-address](https://code.claude.com/docs/en/plugins/install#install-from-a-git-address)).
- `claude plugin install --config key=value` sets `userConfig` options at install. The `userConfig` dialog doesn't open for `--plugin-dir` or shell installs, so use `/plugin configure <name>` there ([cli-reference#plugin-install](https://code.claude.com/docs/en/plugins/cli-reference#plugin-install), [create#the-userconfig-dialog-never-appears](https://code.claude.com/docs/en/plugins/create#the-userconfig-dialog-never-appears)).
- To start over with a local test marketplace, run `claude plugin marketplace remove <name>`. Deleting the folder leaves the declaration in user settings and `known_marketplaces.json` ([create-marketplace#remove-the-marketplace-to-start-over](https://code.claude.com/docs/en/plugins/create-marketplace#remove-the-marketplace-to-start-over), [loading#check-which-stage-a-plugin-reached](https://code.claude.com/docs/en/plugins/loading#check-which-stage-a-plugin-reached)).

---

## 6. Versions and updates

### How the version is computed

Claude Code computes a version for every install. Updates compare that version, and it also names the cache directory. For every source type except `command` ([loading#how-claude-code-computes-the-version](https://code.claude.com/docs/en/plugins/loading#how-claude-code-computes-the-version)):

1. `version` in `plugin.json`
2. Then `version` in the marketplace entry
3. Then derived from the source:

| Source | Version with no `version` field |
| :- | :- |
| `github`, `url`, `git-subdir` | Commit SHA, 12 characters (`git-subdir` also hashes the path) |
| `archive` | SHA-256 digest, 12 characters (the `sha256` pin, or the download's digest) |
| Relative path in a git-hosted marketplace | Commit SHA of the installed directory |
| Local directory, not a git repository | `unknown` |
| `npm` | `unknown` |

A `command` source always gets a 12-character hash of its output, or `<manifest version>-<hash>`. The entry's `version` is ignored for it.

### Pick one versioning strategy

- **Bump `version` on every release.** Users stay on their cached copy until the string changes. If you push commits without bumping, `claude plugin update` reports `already at the latest version` and users keep the old copy.
- **Omit `version`** from both `plugin.json` and the entry. Users then track commits.
- **Don't set it in both places.** `plugin.json` wins silently at runtime, and `claude plugin validate` reports `Entry declares version "<a>" but <path>/plugin.json says "<b>"`.
- `version` is a free string, not checked against semver ([manifest-reference#version](https://code.claude.com/docs/en/plugins/manifest-reference#version)).

Source: [host-marketplace#release-a-new-version](https://code.claude.com/docs/en/plugins/host-marketplace#release-a-new-version)

### How updates reach users

| Path | What happens |
| :- | :- |
| `claude plugin update <name>@<mkt>` | Refreshes the marketplace and installs a new copy if the computed version changed. Loads next session or after `/reload-plugins` |
| `/plugin` > Marketplaces > Update marketplace | Refreshes the listing and updates the plugins installed from it, except `command`-source and `headersHelper` plugins |
| Background auto-update | After the first message of an interactive session, a random delay of up to 10 minutes, then refresh and update. Users see `Plugin updated: <name> · Run /reload-plugins to apply` |

Sources: [publish#ship-updates-to-users](https://code.claude.com/docs/en/plugins/publish#ship-updates-to-users), [install#update-plugins-now](https://code.claude.com/docs/en/plugins/install#update-plugins-now), [loading#when-auto-update-runs](https://code.claude.com/docs/en/plugins/loading#when-auto-update-runs)

Auto-update ([loading#which-marketplaces-and-plugins-auto-update](https://code.claude.com/docs/en/plugins/loading#which-marketplaces-and-plugins-auto-update), [host-marketplace#turn-on-auto-update](https://code.claude.com/docs/en/plugins/host-marketplace#turn-on-auto-update)):

- **Off by default** for your marketplace, the community marketplace, and local marketplaces. It is on for Anthropic's official marketplaces, except `knowledge-work-plugins` and `first-party-plugins`, and for marketplaces added from claude.ai.
- `marketplace.json` has **no field** to turn it on. A user turns it on in `/plugin` > Marketplaces, or an admin sets `"autoUpdate": true` on the managed `extraKnownMarketplaces` entry. A managed value locks the user's toggle.
- `DISABLE_UPDATES=1`, `DISABLE_AUTOUPDATER=1`, or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` turn it off unless `FORCE_AUTOUPDATE_PLUGINS=1` is also set. Plugins whose entry declares a `headersHelper` are skipped.
- When a copied plugin updates mid-session, hooks, MCP servers, and LSP servers keep the old version's path until `/reload-plugins`. Monitors need a session restart.

`claude plugin install name@marketplace` refreshes that marketplace before the lookup. `claude plugin install name` with a bare name reads the cached catalog without refreshing ([loading#when-claude-code-refreshes-a-marketplace-before-an-install](https://code.claude.com/docs/en/plugins/loading#when-claude-code-refreshes-a-marketplace-before-an-install)).

### Tags, pins, and release channels

- **Tag releases** when other plugins declare a version range on yours: `claude plugin tag --push` from the plugin directory creates `<name>--v<version>`. It checks that `plugin.json` and the marketplace entry agree, and refuses a dirty tree or an existing tag. Tag the repository the entry's source points at: the plugin's own repo for `github`, `url`, or `git-subdir`, and the marketplace repo for relative paths ([dependencies#create-a-release-tag](https://code.claude.com/docs/en/plugins/dependencies#create-a-release-tag), [dependencies#release-a-plugin-that-others-depend-on](https://code.claude.com/docs/en/plugins/dependencies#release-a-plugin-that-others-depend-on)).
- **Hold users on a version** with `ref` or `sha` on the entry's source, or tell them to add the marketplace with `#<ref>` ([host-marketplace#hold-users-on-one-version](https://code.claude.com/docs/en/plugins/host-marketplace#hold-users-on-one-version)).
- **Release channels**: two marketplaces with **different top-level names** whose entries point at different refs, for example `stable-tools` on `ref: "stable"` and `latest-tools` on `ref: "latest"`. Give the refs different versions or omit `version` ([host-marketplace#run-release-channels](https://code.claude.com/docs/en/plugins/host-marketplace#run-release-channels)).
- **Earlier compatible release** (users need v2.1.323+): when a user's Claude Code is outside your newest release's `engines` range, Claude Code can install an older tagged release. Set `version` and `engines` in `plugin.json`, not in the entry. Tag each release and keep a compatible one among your five highest tags. Match the entry name to `plugin.json`, and leave the source unpinned ([publish#offer-an-earlier-compatible-release](https://code.claude.com/docs/en/plugins/publish#offer-an-earlier-compatible-release)).

### Rename or remove a plugin

- Never change a published `name`. Change `displayName` for a new label ([publish#rename-or-remove-a-plugin](https://code.claude.com/docs/en/plugins/publish#rename-or-remove-a-plugin)).
- If a rename is unavoidable, add a top-level `renames` map (`"old": "new"`, or `"old": null` for a removed plugin). Claude Code migrates `enabledPlugins` and `pluginConfigs` keys in user, project, and local settings. Treat the map as append-only history. `claude plugin validate .` rejects chains that don't resolve ([host-marketplace#migrate-users-with-a-renames-map](https://code.claude.com/docs/en/plugins/host-marketplace#migrate-users-with-a-renames-map)).
- `"forceRemoveDeletedPlugins": true` uninstalls plugins that are neither listed nor renamed from users' user, project, and local scopes at session start ([host-marketplace#uninstall-removed-plugins-from-users-machines](https://code.claude.com/docs/en/plugins/host-marketplace#uninstall-removed-plugins-from-users-machines)).
- There is no deprecation state, audience field, or install-on-behalf field in `marketplace.json` ([host-marketplace#work-around-what-a-marketplace-cant-do](https://code.claude.com/docs/en/plugins/host-marketplace#work-around-what-a-marketplace-cant-do)).

---

## 7. How plugins load and what gets copied

### In place vs copied

| Origin | Loads from |
| :- | :- |
| `--plugin-dir` folder, skills-directory plugin | In place. A `--plugin-dir` `.zip` or `--plugin-url` archive is extracted to a session temp directory first |
| Relative-path plugin in a marketplace added from a **local path** | In place. Edits apply at the next session start or `/reload-plugins`, with no version bump. `CLAUDE_PLUGIN_ROOT` points at the source directory |
| `command` source in link mode | In place, through links in the cache entry |
| Every other marketplace plugin | A copy in `cache/<marketplace>/<plugin>/<version>/` made at install |

Source: [loading#in-place-and-copied-plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins)

Consequences for authors:

- **Files outside the plugin directory aren't copied.** A script that reads `../shared` works with `--plugin-dir` and fails after a git install. Component paths that resolve outside the plugin root are rejected with `path escapes plugin directory`. On macOS and Linux, any path containing a backslash is rejected too ([loading#paths-that-escape-the-plugin-directory](https://code.claude.com/docs/en/plugins/loading#paths-that-escape-the-plugin-directory)).
- **Symlinks** inside the plugin are preserved. Symlinks to elsewhere in the same marketplace are dereferenced and copied. Symlinks outside the marketplace are skipped. For local-path installs, only symlinks within the plugin survive ([host-marketplace#share-files-within-a-marketplace-with-symlinks](https://code.claude.com/docs/en/plugins/host-marketplace#share-files-within-a-marketplace-with-symlinks)).
- **`${CLAUDE_PLUGIN_ROOT}` changes with every version**, because it points at the version directory. Keep durable state in `${CLAUDE_PLUGIN_DATA}` (`~/.claude/plugins/data/<plugin-id>/`), which survives updates and is deleted on uninstall from the last scope unless `--keep-data` is passed ([loading#find-plugins-on-disk](https://code.claude.com/docs/en/plugins/loading#find-plugins-on-disk)).
- **Old version directories** get an `.orphaned_at` marker on update or uninstall and are removed 14 days later, so running sessions keep working ([loading#cleanup-of-previous-versions](https://code.claude.com/docs/en/plugins/loading#cleanup-of-previous-versions)).
- **`--plugin-dir` at a marketplace root** loads nothing from `plugins/`, and no error appears. Point it at a plugin root, or at a folder of plugins (v2.1.265+) ([create#plugin-dir-at-a-marketplace-root-doesnt-load-the-plugins-under-plugins](https://code.claude.com/docs/en/plugins/create#plugin-dir-at-a-marketplace-root-doesnt-load-the-plugins-under-plugins)).

### Node.js package dependencies

When Claude Code copies a plugin into the cache, it installs the plugin's npm or Bun packages there. This happens only when the plugin root has a `package.json` and a supported lockfile ([loading#when-the-dependency-install-runs](https://code.claude.com/docs/en/plugins/loading#when-the-dependency-install-runs), [loading#limits-on-the-dependency-install](https://code.claude.com/docs/en/plugins/loading#limits-on-the-dependency-install)):

- Lockfiles: `bun.lock`, `npm-shrinkwrap.json`, or `package-lock.json` (`lockfileVersion` 2 or 3). `bun.lockb`, `yarn.lock`, and `pnpm-lock.yaml` get no install. For an `npm` plugin source, ship `npm-shrinkwrap.json`, because npm leaves `package-lock.json` out of published packages.
- Registry packages pinned to exact versions only. Lifecycle scripts don't run (`--ignore-scripts`), npm `overrides` and Bun `patchedDependencies` block the install, and the install times out after 60 seconds.
- Relative-path plugins loaded in place get no install. Install the packages yourself, or install them from a hook into `${CLAUDE_PLUGIN_DATA}`. Use the same hook approach for anything the automatic install can't provide, such as Python packages.

### Name conflicts

When plugins from different origins share a manifest name, the order is: managed `enabledPlugins`, then `--plugin-dir`/`--plugin-url`/`CLAUDE_CODE_PLUGIN_DIRS`, then installed marketplace plugin, then skills-directory plugin, then synced plugin. A `--plugin-dir` copy silently replaces a same-named installed plugin. Only the `--debug` log records it. `"<name>@inline": false` in settings stops a session-only copy from shadowing ([loading#name-conflicts](https://code.claude.com/docs/en/plugins/loading#name-conflicts)).

---

## 8. Plugin dependencies (distribution behavior)

The `dependencies` field syntax is in [../schemas/plugin-manifest.md](../schemas/plugin-manifest.md). What happens for users:

- Installing a plugin also installs and enables its dependencies at the same scope. Disabling a plugin that another enabled plugin needs is refused. Auto-installed dependencies stay after uninstall until `claude plugin prune` ([install#plugins-with-dependencies](https://code.claude.com/docs/en/plugins/install#plugins-with-dependencies)).
- Missing dependencies also install on `/reload-plugins`, on marketplace auto-update, on `claude plugin update` (v2.1.319+), and on `claude plugin marketplace add` ([dependencies#when-a-dependency-installs-automatically](https://code.claude.com/docs/en/plugins/dependencies#when-a-dependency-installs-automatically)).
- A dependency from another marketplace installs only if the root marketplace lists that marketplace in `allowCrossMarketplaceDependenciesOn`, or the user already has the dependency enabled at the same scope ([dependencies#depend-on-a-plugin-from-another-marketplace](https://code.claude.com/docs/en/plugins/dependencies#depend-on-a-plugin-from-another-marketplace)).
- Version ranges resolve against `<name>--v<version>` git tags for git-backed sources. For `npm`, `archive`, and `command` sources the range is checked at load against the dependency's `plugin.json` `version` ([dependencies#constrain-a-dependency-that-has-a-non-git-source](https://code.claude.com/docs/en/plugins/dependencies#constrain-a-dependency-that-has-a-non-git-source)).
- A plugin with only `name` and `dependencies` is a valid bundle, so a team can install a curated set with one command ([dependencies#bundle-plugins-for-a-team](https://code.claude.com/docs/en/plugins/dependencies#bundle-plugins-for-a-team)).
- Test together locally: `claude --plugin-dir ./my-dependency --plugin-dir ./my-plugin`. Ranges aren't checked against local copies ([dependencies#test-a-plugin-and-its-dependency-locally](https://code.claude.com/docs/en/plugins/dependencies#test-a-plugin-and-its-dependency-locally)).

---

## 9. Team and organization rollout

### Private repositories and credentials

Claude Code runs `git` non-interactively with whatever credentials the user's machine already has. `marketplace.json` has no token field ([host-marketplace#grant-access-to-a-private-marketplace](https://code.claude.com/docs/en/plugins/host-marketplace#grant-access-to-a-private-marketplace)):

- **SSH**: the key must work without a passphrase prompt (for example, loaded in `ssh-agent`), and the host must already be in `known_hosts`.
- **HTTPS**: a credential helper may supply a stored credential but can't prompt. `GIT_ASKPASS` isn't run. On GitHub: `gh auth login`, then `gh auth setup-git`.
- **`owner/repo` shorthand**: SSH if `ssh -T git@github.com` succeeds, otherwise HTTPS. Tell users without a GitHub SSH key to set `CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1`. In-session `/plugin` installs of `github` plugin sources don't fall back to HTTPS on their own ([host-marketplace#serve-users-who-have-no-git-host-account](https://code.claude.com/docs/en/plugins/host-marketplace#serve-users-who-have-no-git-host-account)).
- **Background auto-update** uses credential helpers without prompting. A `GITHUB_TOKEN` environment variable alone doesn't authenticate, only through a helper such as `gh`'s. `CLAUDE_CODE_PLUGIN_KEEP_MARKETPLACE_ON_FAILURE=1` keeps the existing checkout when the check fails ([host-marketplace#what-background-auto-update-does-with-credentials](https://code.claude.com/docs/en/plugins/host-marketplace#what-background-auto-update-does-with-credentials)).
- **Users without a git account**: use `archive` entries pinned with `sha256`, public `https://` `url` or `git-subdir` sources, or a `directory` marketplace on a shared mount.
- **CI**: configure a credential helper first. On GitHub Actions, export a token with read access as `GH_TOKEN`, then run `gh auth setup-git` ([org#seed-containers-and-ci](https://code.claude.com/docs/en/plugins/org#seed-containers-and-ci)).

### Per repository

Run `claude plugin marketplace add your-org/your-marketplace --scope project` once and commit the `.claude/settings.json` it writes. To pre-enable plugins, add `enabledPlugins` to the same file:

```json
{
  "extraKnownMarketplaces": {
    "your-marketplace": {
      "source": { "source": "github", "repo": "your-org/your-marketplace" }
    }
  },
  "enabledPlugins": {
    "deploy-helper@your-marketplace": true
  }
}
```

What this does and doesn't do ([host-marketplace#register-the-marketplace-for-everyone-in-a-repository](https://code.claude.com/docs/en/plugins/host-marketplace#register-the-marketplace-for-everyone-in-a-repository), [org#require-plugins-per-repository](https://code.claude.com/docs/en/plugins/org#require-plugins-per-repository), [loading#enabled-in-project-settings-but-not-installed](https://code.claude.com/docs/en/plugins/loading#enabled-in-project-settings-but-not-installed)):

- The `extraKnownMarketplaces` key must equal the marketplace's own `name`. The entry is honored only after the contributor accepts the workspace trust dialog for that folder. In an untrusted folder, including a `-p` run, it is ignored without a message.
- `enabledPlugins` in project settings **doesn't install** anything. Each contributor runs `claude plugin install deploy-helper@your-marketplace --scope project` once per clone. Until then, `/plugin` shows an `isn't installed here` error.
- Exceptions: a relative-path plugin in a marketplace added from a local path loads with nothing to run, and seed directories need no install.
- Claude Code fetches a plugin with an external source only when user settings, an untracked `.claude/settings.local.json`, `--settings`, or managed settings set it to `true`.
- Anthropic-hosted cloud sessions don't add repository `extraKnownMarketplaces`, because they don't show the trust dialog ([loading#plugins-shared-through-a-repository](https://code.claude.com/docs/en/plugins/loading#plugins-shared-through-a-repository)).

A plugin checked into `<repo>/.claude/skills/<name>/` (with `.claude-plugin/plugin.json`) loads after the trust check. Its MCP servers need per-server approval. MCPB bundles and server files outside the plugin are skipped, and its monitors don't load. It loads only from the session's primary working directory, not from parent directories ([loading#trust-check-and-component-limits-for-repository-plugins](https://code.claude.com/docs/en/plugins/loading#trust-check-and-component-limits-for-repository-plugins), [loading#check-why-a-repository-plugin-didnt-load](https://code.claude.com/docs/en/plugins/loading#check-why-a-repository-plugin-didnt-load)).

### Organization-wide (managed settings)

An admin registers the marketplace and force-enables plugins in managed settings. Claude Code installs them at the user's next session start, and users can't disable them ([org#require-a-marketplace-and-its-plugins](https://code.claude.com/docs/en/plugins/org#require-a-marketplace-and-its-plugins)):

```json
{
  "extraKnownMarketplaces": {
    "your-marketplace": {
      "source": { "source": "github", "repo": "your-org/your-marketplace" },
      "autoUpdate": true
    }
  },
  "enabledPlugins": {
    "code-formatter@your-marketplace": true,
    "deploy-helper@your-marketplace": true
  }
}
```

| Key | Where | What it does |
| :- | :- | :- |
| `enabledPlugins` | Any settings file | `"name@mkt": true/false`. Managed `true` force-enables, managed `false` blocks and hides |
| `extraKnownMarketplaces` | Any settings file | Registers marketplaces by name. Source types: `github`, `git`, `url`, `file`, `directory`, `settings` (inline catalog). Optional `autoUpdate`. Same-name entries don't merge: the highest-precedence entry wins whole |
| `strictKnownMarketplaces` | Managed | Allowlist of marketplace sources. `[]` blocks every source, including the official one. Checked before any download and again at session start. Without `{ "source": "skills-dir" }`, skills-directory plugins stop loading |
| `blockedMarketplaces` | Managed | Blocklist, checked before the allowlist |
| `disableSideloadFlags` | Managed | Rejects `--plugin-dir`, `--plugin-url`, and `CLAUDE_CODE_PLUGIN_DIRS`, among others |
| `strictPluginOnlyCustomization` | Managed | Blocks user and project skills, agents, hooks, and MCP, and stops skills-directory plugins |
| `allowManagedHooksOnly` | Managed | Only managed hooks and hooks of plugins force-enabled in managed `enabledPlugins` run |
| `disableCommandPluginSources` | Managed | Blocks `command` sources and `headersHelper`. When unset, follows `allowManagedHooksOnly` |
| `allowManagedPermissionRulesOnly` | Managed | Ignores `allowed-tools` in plugin skills and commands, except from exempt sources |
| `pluginTrustMessage` | Managed | Appends text to the install trust warning |
| `pluginSuggestionMarketplaces` | Managed | Marketplaces whose `relevance` signals may produce install suggestions |
| `pluginConfigs` | User or managed | Stored non-sensitive `userConfig` answers. Ignored in project and local settings |
| `syncClaudeAiPlugins` | User, local, managed | `false` stops `@synced` plugins (v2.1.273+) |

Sources: [org#control-matrix](https://code.claude.com/docs/en/plugins/org#control-matrix), [settings-reference#enabledplugins](https://code.claude.com/docs/en/settings-reference#enabledplugins), [settings-reference#extraknownmarketplaces](https://code.claude.com/docs/en/settings-reference#extraknownmarketplaces), [settings-reference#pluginconfigs](https://code.claude.com/docs/en/settings-reference#pluginconfigs), [org#keep-skills-directory-plugins-loading](https://code.claude.com/docs/en/plugins/org#keep-skills-directory-plugins-loading)

The aliases `additionalMarketplaces` and `allowedMarketplaces` need v2.1.232+. Older clients ignore them, so keep the canonical names for mixed fleets ([org#aliases-for-the-marketplace-keys](https://code.claude.com/docs/en/plugins/org#aliases-for-the-marketplace-keys)).

### Containers and CI

- **Seed directory**: at build time, run `CLAUDE_CODE_PLUGIN_CACHE_DIR=/opt/claude-seed claude plugin marketplace add ...` and then `... claude plugin install ...`. At runtime, set `CLAUDE_CODE_PLUGIN_SEED_DIR=/opt/claude-seed`. Seeds are read-only and auto-update is forced off. Plugins still need `enabledPlugins` ([org#seed-containers-and-ci](https://code.claude.com/docs/en/plugins/org#seed-containers-and-ci)).
- In `-p` and CI runs, installs run in the background, so a plugin can be missing from the first turn. `CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1` makes the run wait ([org#when-each-surface-applies-the-plugin-keys](https://code.claude.com/docs/en/plugins/org#when-each-surface-applies-the-plugin-keys)).
- To confirm what loaded in CI, run `claude -p --output-format stream-json --verbose`. The `init` event lists `plugins` ([org#confirm-the-rollout](https://code.claude.com/docs/en/plugins/org#confirm-the-rollout)).

---

## 10. Measure cost and test behavior

- **Token cost**: `claude plugin details <name>`, or `claude --plugin-dir ./my-plugin plugin details my-plugin` before install. `Always-on` is what every session pays for skill, agent, and command names plus `description` and `when_to_use`. Shorten descriptions or split the plugin to lower it, then re-check that skills still trigger. Only official-marketplace plugins show **Context cost** to users before install ([measure#measure-what-a-plugin-costs](https://code.claude.com/docs/en/plugins/measure#measure-what-a-plugin-costs), [measure#lower-the-always-on-figure](https://code.claude.com/docs/en/plugins/measure#lower-the-always-on-figure), [measure#cost-shown-to-users-before-install](https://code.claude.com/docs/en/plugins/measure#cost-shown-to-users-before-install)).
- **Usage**: Claude Code doesn't report usage back to authors. Org admins can see it through OpenTelemetry events and the Analytics API ([measure#check-whether-a-plugin-is-used](https://code.claude.com/docs/en/plugins/measure#check-whether-a-plugin-is-used)).
- **Evals** (v2.1.269+): `claude plugin eval` runs the cases in `evals/` with and without the plugin and scores the difference. `claude plugin eval init` drafts a suite. Each run is a real model call billed to your account. In CI, pass `--trust-plugin`, `--json results.json`, pinned `--model` and `--judge-model`, `--no-publish`, and `--max-cost-usd`. Add `results/` to `.gitignore` ([plugin-evals#requirements](https://code.claude.com/docs/en/plugin-evals#requirements), [plugin-evals#run-evals-in-ci](https://code.claude.com/docs/en/plugin-evals#run-evals-in-ci)).
- **Suggestions**: a `relevance` block on a marketplace entry lets Claude Code suggest the plugin, but only when an admin lists your marketplace in managed `pluginSuggestionMarketplaces` and declares its source in the same policy ([relevance#enable-suggestions-in-managed-settings](https://code.claude.com/docs/en/plugins/relevance#enable-suggestions-in-managed-settings)).

---

## 11. Trust and security

What users accept when they install your plugin ([security#understand-what-a-plugin-can-do](https://code.claude.com/docs/en/plugins/security#understand-what-a-plugin-can-do)):

- Hooks, monitors, mods, and MCP and LSP servers run with the user's privileges **outside the sandbox**. Permission rules cover only Claude's tool calls, such as calls to your MCP tools or Bash running a file from your `bin/`.
- Skills, commands, and agents enter Claude's context as instructions.
- With auto-update on, the files a user reviewed can change on disk.

Before installing, every user sees the same fixed trust warning. Reviewers are told to read `hooks/hooks.json`, `.mcp.json`, and every file in `bin/`, and to run `claude --plugin-dir <dir> plugin details <name>` for a component inventory. Keep those files short and readable, and say in the README what each hook and server runs ([security#review-a-plugin-before-you-install](https://code.claude.com/docs/en/plugins/security#review-a-plugin-before-you-install)).

Refusals that a marketplace author can trigger:

- An official or community marketplace name (for example `claude-plugins-official` or `claude-community`) from a source outside `github.com/anthropics/` is refused as an untrusted source. Pick a name that is clearly yours ([security#identify-anthropics-marketplaces-by-name](https://code.claude.com/docs/en/plugins/security#identify-anthropics-marketplaces-by-name), [security#untrusted-marketplace-sources-and-failed-integrity-checks](https://code.claude.com/docs/en/plugins/security#untrusted-marketplace-sources-and-failed-integrity-checks)).
- An `archive` entry whose download doesn't match its `sha256` pin is refused.
- A `command` source or `headersHelper` command is shown and must be accepted on each single-plugin install or update from the plugin's view in `/plugin`, from `claude plugin install`/`update`, or from the VS Code Manage plugins dialog. It is refused in bulk installs, suggestions, dependency installs, and background auto-update.  Scripts pass `--yes` or `--accept-command <sha256>` ([host-marketplace#how-users-accept-a-headershelper-command](https://code.claude.com/docs/en/plugins/host-marketplace#how-users-accept-a-headershelper-command), [host-marketplace#installs-and-updates-that-refuse-a-command-instead-of-asking](https://code.claude.com/docs/en/plugins/host-marketplace#installs-and-updates-that-refuse-a-command-instead-of-asking)).

---

## Sources

- https://code.claude.com/docs/en/plugins/publish
- https://code.claude.com/docs/en/plugins/install
- https://code.claude.com/docs/en/plugins/loading
- https://code.claude.com/docs/en/plugins/host-marketplace
- https://code.claude.com/docs/en/plugins/create-marketplace
- https://code.claude.com/docs/en/plugins/cli-reference
- https://code.claude.com/docs/en/plugins/dependencies
- https://code.claude.com/docs/en/plugins/org
- https://code.claude.com/docs/en/plugins/security
- https://code.claude.com/docs/en/plugins/measure
- https://code.claude.com/docs/en/plugins/relevance
- https://code.claude.com/docs/en/plugins/cli-hints
- https://code.claude.com/docs/en/plugins/create
- https://code.claude.com/docs/en/plugins/manifest-reference
- https://code.claude.com/docs/en/plugins/marketplace-reference
- https://code.claude.com/docs/en/plugins/troubleshooting
- https://code.claude.com/docs/en/settings-reference
- https://code.claude.com/docs/en/plugin-evals
