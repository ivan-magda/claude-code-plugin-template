# Claude Code docs mirror

Verbatim copies of the official Claude Code documentation pages that matter for building plugins, fetched from https://code.claude.com/docs/en/ on **2026-12-11**. The official site is the source of truth; these copies exist so the `plugin-development` toolkit and its reviewers can check claims offline and diff changes between refreshes.

Each file `docs/<path>.md` is the page `https://code.claude.com/docs/en/<path>`, except three files that keep their older names:

| File | Current page | Why |
| :- | :- | :- |
| `plugins.md` | `plugins/overview` | The old `/plugins` URL now redirects there |
| `plugins-reference.md` | `plugins/manifest-reference` | The old `/plugins-reference` URL now redirects there |
| `plugin-marketplaces.md` | `plugins/create-marketplace` | The old `/plugin-marketplaces` URL now redirects there |

The old `slash-commands` page is no longer mirrored: custom commands were merged into skills, and its URL now redirects to `skills` (see `skills.md`). Built-in commands are in `commands.md`.

Links inside the pages point to the official site.

## Index

### Plugins: build and structure

| File | Page | Source |
| :- | :- | :- |
| [plugins.md](plugins.md) | Plugins overview | [plugins/overview](https://code.claude.com/docs/en/plugins/overview) (legacy name) |
| [plugins/create.md](plugins/create.md) | Create a Claude Code plugin | [plugins/create](https://code.claude.com/docs/en/plugins/create) |
| [plugins/components.md](plugins/components.md) | Add components to a plugin | [plugins/components](https://code.claude.com/docs/en/plugins/components) |
| [plugins-reference.md](plugins-reference.md) | Plugin manifest reference | [plugins/manifest-reference](https://code.claude.com/docs/en/plugins/manifest-reference) (legacy name) |
| [plugins/loading.md](plugins/loading.md) | Plugin loading reference | [plugins/loading](https://code.claude.com/docs/en/plugins/loading) |
| [plugins/dependencies.md](plugins/dependencies.md) | Plugin dependencies | [plugins/dependencies](https://code.claude.com/docs/en/plugins/dependencies) |
| [plugins/code-intelligence.md](plugins/code-intelligence.md) | Code intelligence plugins | [plugins/code-intelligence](https://code.claude.com/docs/en/plugins/code-intelligence) |
| [plugin-evals.md](plugin-evals.md) | Test plugins with evals | [plugin-evals](https://code.claude.com/docs/en/plugin-evals) |
| [plugins/troubleshooting.md](plugins/troubleshooting.md) | Troubleshoot plugins | [plugins/troubleshooting](https://code.claude.com/docs/en/plugins/troubleshooting) |

### Plugins: marketplaces and distribution

| File | Page | Source |
| :- | :- | :- |
| [plugin-marketplaces.md](plugin-marketplaces.md) | Create a marketplace | [plugins/create-marketplace](https://code.claude.com/docs/en/plugins/create-marketplace) (legacy name) |
| [plugins/marketplace-reference.md](plugins/marketplace-reference.md) | Marketplace reference | [plugins/marketplace-reference](https://code.claude.com/docs/en/plugins/marketplace-reference) |
| [plugins/host-marketplace.md](plugins/host-marketplace.md) | Host and maintain a marketplace | [plugins/host-marketplace](https://code.claude.com/docs/en/plugins/host-marketplace) |
| [plugins/publish.md](plugins/publish.md) | Publish and distribute a plugin | [plugins/publish](https://code.claude.com/docs/en/plugins/publish) |
| [plugins/install.md](plugins/install.md) | Install and manage plugins | [plugins/install](https://code.claude.com/docs/en/plugins/install) |
| [plugins/cli-reference.md](plugins/cli-reference.md) | Plugin commands reference | [plugins/cli-reference](https://code.claude.com/docs/en/plugins/cli-reference) |
| [plugins/security.md](plugins/security.md) | Plugin security and trust | [plugins/security](https://code.claude.com/docs/en/plugins/security) |
| [plugins/org.md](plugins/org.md) | Manage Claude Code plugins for your organization | [plugins/org](https://code.claude.com/docs/en/plugins/org) |
| [plugins/anthropic-marketplaces.md](plugins/anthropic-marketplaces.md) | Anthropic's marketplaces | [plugins/anthropic-marketplaces](https://code.claude.com/docs/en/plugins/anthropic-marketplaces) |
| [plugins/measure.md](plugins/measure.md) | Measure plugin cost and usage | [plugins/measure](https://code.claude.com/docs/en/plugins/measure) |
| [plugins/cli-hints.md](plugins/cli-hints.md) | Recommend your plugin from your CLI | [plugins/cli-hints](https://code.claude.com/docs/en/plugins/cli-hints) |
| [plugins/relevance.md](plugins/relevance.md) | Recommend plugins for your org | [plugins/relevance](https://code.claude.com/docs/en/plugins/relevance) |

### Mods (JavaScript hooks modules)

| File | Page | Source |
| :- | :- | :- |
| [plugins/mods/overview.md](plugins/mods/overview.md) | Mods overview | [plugins/mods/overview](https://code.claude.com/docs/en/plugins/mods/overview) |
| [plugins/mods/create.md](plugins/mods/create.md) | Create a mod | [plugins/mods/create](https://code.claude.com/docs/en/plugins/mods/create) |
| [plugins/mods/reference.md](plugins/mods/reference.md) | Mods reference | [plugins/mods/reference](https://code.claude.com/docs/en/plugins/mods/reference) |
| [plugins/mods/events.md](plugins/mods/events.md) | React to events with a mod | [plugins/mods/events](https://code.claude.com/docs/en/plugins/mods/events) |
| [plugins/mods/interface.md](plugins/mods/interface.md) | Draw in the interface with a mod | [plugins/mods/interface](https://code.claude.com/docs/en/plugins/mods/interface) |
| [plugins/mods/api.md](plugins/mods/api.md) | Use the mods API | [plugins/mods/api](https://code.claude.com/docs/en/plugins/mods/api) |
| [plugins/mods/test.md](plugins/mods/test.md) | Test a mod | [plugins/mods/test](https://code.claude.com/docs/en/plugins/mods/test) |
| [plugins/mods/troubleshoot.md](plugins/mods/troubleshoot.md) | Troubleshoot a mod | [plugins/mods/troubleshoot](https://code.claude.com/docs/en/plugins/mods/troubleshoot) |

### Skills, commands, subagents, workflows

| File | Page | Source |
| :- | :- | :- |
| [skills.md](skills.md) | Extend Claude with skills | [skills](https://code.claude.com/docs/en/skills) |
| [commands.md](commands.md) | Commands | [commands](https://code.claude.com/docs/en/commands) |
| [sub-agents.md](sub-agents.md) | Create custom subagents | [sub-agents](https://code.claude.com/docs/en/sub-agents) |
| [workflows.md](workflows.md) | Orchestrate subagents at scale with dynamic workflows | [workflows](https://code.claude.com/docs/en/workflows) |
| [output-styles.md](output-styles.md) | Output styles | [output-styles](https://code.claude.com/docs/en/output-styles) |

### Hooks

| File | Page | Source |
| :- | :- | :- |
| [hooks.md](hooks.md) | Hooks reference | [hooks](https://code.claude.com/docs/en/hooks) |
| [hooks-guide.md](hooks-guide.md) | Automate actions with hooks | [hooks-guide](https://code.claude.com/docs/en/hooks-guide) |

### MCP and other integrations

| File | Page | Source |
| :- | :- | :- |
| [mcp.md](mcp.md) | Connect Claude Code to tools via MCP | [mcp](https://code.claude.com/docs/en/mcp) |
| [channels-reference.md](channels-reference.md) | Channels reference | [channels-reference](https://code.claude.com/docs/en/channels-reference) |
| [statusline.md](statusline.md) | Customize your status line | [statusline](https://code.claude.com/docs/en/statusline) |
| [agent-sdk/plugins.md](agent-sdk/plugins.md) | Plugins in the SDK | [agent-sdk/plugins](https://code.claude.com/docs/en/agent-sdk/plugins) |

### Settings, permissions, tools

| File | Page | Source |
| :- | :- | :- |
| [settings.md](settings.md) | Settings files and precedence | [settings](https://code.claude.com/docs/en/settings) |
| [settings-reference.md](settings-reference.md) | All settings | [settings-reference](https://code.claude.com/docs/en/settings-reference) |
| [permissions.md](permissions.md) | Configure permissions | [permissions](https://code.claude.com/docs/en/permissions) |
| [permission-modes.md](permission-modes.md) | Choose a permission mode | [permission-modes](https://code.claude.com/docs/en/permission-modes) |
| [env-vars.md](env-vars.md) | Environment variables | [env-vars](https://code.claude.com/docs/en/env-vars) |
| [tools-reference.md](tools-reference.md) | Tools reference | [tools-reference](https://code.claude.com/docs/en/tools-reference) |
| [claude-directory.md](claude-directory.md) | Explore the .claude directory | [claude-directory](https://code.claude.com/docs/en/claude-directory) |
## Refresh

The mirror updates itself. Every Monday the [Sync docs mirror](../.github/workflows/sync-docs.yml) workflow runs `scripts/sync-docs.sh`, checks the `plugin-authoring` skill against the new pages, and opens or updates one pull request (`automation/docs-sync`) when anything changed. The pull request description lists:

- pages that changed or were added;
- pages that failed to download, moved (their URL now redirects), or dropped out of the official index [llms.txt](https://code.claude.com/docs/llms.txt);
- relevant pages in `llms.txt` that aren't mirrored yet;
- whether the skill still covers every hook event and field the docs list (`scripts/check-doc-coverage.py`) and whether its doc links still resolve (`scripts/check-doc-links.py`). If not, the title ends with "(skill needs update)".

Image URLs whose CDN hash changes on every docs deploy don't count as changes, so a quiet week produces no pull request.

Failed, moved, unlisted, or new pages don't change `docs/` by themselves, so they can't open a pull request. When any appear, the run fails (GitHub emails the failure) and the report is in the run summary: update `scripts/docs-pages.txt` accordingly. Fix the skill in a separate pull request rather than on `automation/docs-sync`, because the next sync regenerates that branch.

Which pages are mirrored is set in [`scripts/docs-pages.txt`](../scripts/docs-pages.txt): one line per page (`<file> <url path>`), plus `skip <url path>` lines for relevant pages left out on purpose. To refresh by hand, run:

```bash
scripts/sync-docs.sh            # writes the report to stdout
python3 scripts/check-doc-coverage.py
python3 scripts/check-doc-links.py docs plugins/plugin-development README.md docs/README.md
```

Every page is also available as Markdown at its URL plus `.md`.
