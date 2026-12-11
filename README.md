# Claude Code Plugin Marketplace Template

Create and distribute Claude Code plugins for your team or community. This GitHub template gives you a working marketplace, a plugin development toolkit, CI validation, and a local mirror of the official plugin docs.

[![GitHub stars](https://img.shields.io/github/stars/ivan-magda/claude-code-plugin-template?style=social)](https://github.com/ivan-magda/claude-code-plugin-template/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/ivan-magda/claude-code-plugin-template?style=social)](https://github.com/ivan-magda/claude-code-plugin-template/network/members)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Validate Plugins](https://github.com/ivan-magda/claude-code-plugin-template/actions/workflows/validate-plugins.yml/badge.svg)](https://github.com/ivan-magda/claude-code-plugin-template/actions/workflows/validate-plugins.yml)

## Features

- **Skip the boilerplate.** Marketplace file, plugin manifests, and GitHub Actions validation come ready to use.
- **Plugin development toolkit.** Scaffold plugins skills-first, add agents and hooks, validate with the official validator, and review before release.
- **Team distribution.** Register the marketplace for everyone who works in a repository.
- **Docs and a working example.** A mirror of the official plugin, skill, hook, and marketplace docs, plus a `hello-world` plugin you can copy.

## What's included

| Component | Description |
| :- | :- |
| **Marketplace** | `.claude-plugin/marketplace.json` following the [marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference#top-level-fields) |
| **Plugin development toolkit** | `plugin-development`: 7 action skills (`/plugin-development:init`, `add-skill`, ...), a `plugin-authoring` reference skill, a reviewer agent, and a hook that re-validates plugin files after edits |
| **Example plugin** | `hello-world`, a minimal working plugin |
| **CI** | GitHub Actions that check the marketplace and every plugin on each push and PR, plus a weekly job that refreshes the docs mirror and opens a PR when the docs change |
| **Docs mirror** | [`docs/`](docs/README.md): official pages on plugins, marketplaces, skills, subagents, hooks, MCP, settings, and permissions |

## Quick start

### 1. Create your marketplace

Click **Use this template** on GitHub, then clone your repository:

```bash
git clone https://github.com/your-org/your-marketplace-name.git
cd your-marketplace-name
```

### 2. Customize the marketplace

Edit `.claude-plugin/marketplace.json`. Change the top-level `name`, `owner`, and `metadata.description`, and keep the existing `plugins` entries for now:

```json
{
  "name": "acme-plugins",
  "owner": {
    "name": "Your Organization",
    "email": "team@your-org.com"
  },
  "metadata": {
    "description": "Claude Code plugins for our team"
  },
  "plugins": [ "...keep the existing entries..." ]
}
```

The marketplace `name` is what users type after `@` when installing (`my-plugin@acme-plugins`). It may contain letters, digits, `.`, `_`, and `-`, must start with a letter or digit, and can't be one of the names reserved for Anthropic. Pick one other marketplaces are unlikely to use ([Reserved names](https://code.claude.com/docs/en/plugins/marketplace-reference#reserved-names)). The rest of this README uses `my-team-plugin-marketplace`, the name the template ships with.

### 3. Install the plugin development toolkit

From the repository root, start Claude Code and run:

```
/plugin marketplace add ./
/plugin install plugin-development@my-team-plugin-marketplace
```

The same from your shell: `claude plugin marketplace add ./` and `claude plugin install plugin-development@my-team-plugin-marketplace`. A relative path must start with `./` or `../`; otherwise it's read as a GitHub repository ([Add a marketplace](https://code.claude.com/docs/en/plugins/install#add-a-marketplace)).

### 4. Create your first plugin

```
/plugin-development:init my-plugin
/plugin-development:add-skill review "Review a PR for our style rules. Use when asked to review a PR."
/plugin-development:validate plugins/my-plugin
```

Then try it: `claude --plugin-dir ./plugins/my-plugin`, and run `/reload-plugins` after each edit.

Official alternatives: `claude plugin init <name>` scaffolds a personal plugin under `~/.claude/skills/<name>/` ([plugin init](https://code.claude.com/docs/en/plugins/cli-reference#plugin-init)), and the [Create a plugin](https://code.claude.com/docs/en/plugins/create) tutorial walks through it by hand.

## Plugin development skills

| Skill | Purpose |
| :- | :- |
| `/plugin-development:init <name>` | Scaffold a plugin (manifest, README, starter skill) and register it in the marketplace |
| `/plugin-development:add-skill <name> "<description>"` | Add a skill, the preferred component for actions and knowledge |
| `/plugin-development:add-command <name> "<description>"` | Add a flat command file (older form of skills) |
| `/plugin-development:add-agent <name> "<description>"` | Add a subagent |
| `/plugin-development:add-hook <Event> [matcher]` | Add a hook and its script |
| `/plugin-development:validate [path]` | Run `claude plugin validate`, then extra checks |
| `/plugin-development:test-local [path]` | Load a plugin with `--plugin-dir` or through a local marketplace |

Details: [plugin-development README](plugins/plugin-development/README.md).

## Repository structure

```
├── .claude-plugin/
│   └── marketplace.json          # marketplace definition
├── .github/workflows/
│   ├── validate-plugins.yml      # CI validation
│   └── sync-docs.yml             # weekly docs refresh -> pull request
├── docs/                         # mirror of the official docs (see docs/README.md)
│   ├── plugins/                  # plugin pages: create, components, loading, marketplaces, mods, ...
│   ├── hooks.md, hooks-guide.md
│   ├── skills.md, sub-agents.md
│   ├── mcp.md, settings.md, settings-reference.md, permissions.md, ...
│   └── README.md                 # index: each file -> its source URL
├── scripts/                      # docs sync and skill-vs-docs checks
└── plugins/
    ├── hello-world/              # example plugin
    └── plugin-development/       # development toolkit
```

## Team distribution

To register the marketplace for everyone who works in one of your repositories, run this once in that repository and commit the `.claude/settings.json` it writes ([Register the marketplace for everyone in a repository](https://code.claude.com/docs/en/plugins/host-marketplace#register-the-marketplace-for-everyone-in-a-repository)):

```bash
claude plugin marketplace add your-org/your-marketplace-name --scope project
```

The resulting setting looks like this:

```json
{
  "extraKnownMarketplaces": {
    "my-team-plugin-marketplace": {
      "source": {
        "source": "github",
        "repo": "your-org/your-marketplace-name"
      }
    }
  }
}
```

What happens for teammates ([Require plugins per repository](https://code.claude.com/docs/en/plugins/org#require-plugins-per-repository)):

- Claude Code registers the marketplace once they accept the workspace trust dialog for the folder. In untrusted folders the entry is ignored without a message.
- Listing plugins in `enabledPlugins` doesn't install them. Each contributor runs `claude plugin install <plugin>@my-team-plugin-marketplace --scope project` once.

Organization-wide rollout (managed settings, allowlists) is covered in [Manage plugins for your organization](https://code.claude.com/docs/en/plugins/org).

## Installing from GitHub

```
/plugin marketplace add your-org/your-marketplace-name
/plugin install plugin-name@my-team-plugin-marketplace
```

Updates: third-party marketplaces don't auto-update by default. Users refresh with `/plugin marketplace update my-team-plugin-marketplace`, or update one plugin with `claude plugin update <plugin>@my-team-plugin-marketplace`. A plugin with a `version` only updates when that string changes, so bump it on every release or omit it to track commits ([Versions and updates](https://code.claude.com/docs/en/plugins/loading#versions-and-updates)).

## Local testing

```bash
claude plugin validate ./plugins/my-plugin        # check manifest and frontmatter
claude --plugin-dir ./plugins/my-plugin           # load for one session
```

In the session, run `/reload-plugins` after each edit and check `/plugin` for errors. To test the real install path, add this repository as a marketplace (`/plugin marketplace add ./`) and install from it. Plugins from a local-path marketplace load in place, so edits apply after `/reload-plugins` without reinstalling ([In-place and copied plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins)).

## Uninstalling

```bash
claude plugin uninstall plugin-name@my-team-plugin-marketplace   # one plugin
claude plugin marketplace remove my-team-plugin-marketplace      # the marketplace and every plugin installed from it
```

Deleting the cloned folder doesn't unregister the marketplace; remove it with the command above ([plugin marketplace remove](https://code.claude.com/docs/en/plugins/cli-reference#plugin-marketplace-remove)).

## Creating plugins manually

1. Create the plugin directory and manifest:

   ```bash
   mkdir -p plugins/my-plugin/.claude-plugin plugins/my-plugin/skills/hello
   ```

   `plugins/my-plugin/.claude-plugin/plugin.json`:

   ```json
   {
     "name": "my-plugin",
     "version": "0.1.0",
     "description": "What your plugin does",
     "author": { "name": "Your Name" }
   }
   ```

   The name is permanent once published, should be kebab-case, and can't start with `claude-`, `anthropic-`, `anthropics-`, or `cc-plugin-` ([name](https://code.claude.com/docs/en/plugins/manifest-reference#name)).

2. Add a skill at `plugins/my-plugin/skills/hello/SKILL.md`:

   ```markdown
   ---
   description: Greet the user. Use when the user asks for a greeting.
   disable-model-invocation: true
   ---

   Greet the user warmly and ask how you can help.
   ```

   It runs as `/my-plugin:hello` ([Create a plugin](https://code.claude.com/docs/en/plugins/create#create-your-first-plugin)).

3. Register it in `.claude-plugin/marketplace.json`. Keep the entry `name` equal to the manifest `name`, and set `version` in `plugin.json` only:

   ```json
   {
     "name": "my-plugin",
     "source": "./plugins/my-plugin",
     "description": "What your plugin does",
     "category": "productivity"
   }
   ```

4. Validate: `claude plugin validate . && claude plugin validate ./plugins/my-plugin`.

## Documentation

- **Local mirror:** [docs/README.md](docs/README.md) lists every mirrored page with its source URL.
- **Official docs:** [Plugins overview](https://code.claude.com/docs/en/plugins/overview), [Create a plugin](https://code.claude.com/docs/en/plugins/create), [Plugin components](https://code.claude.com/docs/en/plugins/components), [Plugin manifest reference](https://code.claude.com/docs/en/plugins/manifest-reference), [Create a marketplace](https://code.claude.com/docs/en/plugins/create-marketplace), [Marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference), [Skills](https://code.claude.com/docs/en/skills), [Hooks](https://code.claude.com/docs/en/hooks).

## Example plugins

### hello-world

A minimal plugin with one command:

```
/hello-world:hello World
```

### plugin-development

The toolkit for building and validating plugins: 7 action skills, the `plugin-authoring` reference skill, the `plugin-reviewer` agent, and a post-edit validation hook. See the [plugin-development README](plugins/plugin-development/README.md).

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-plugin`)
3. Make your changes
4. Validate: `claude plugin validate . --strict` and `claude plugin validate ./plugins/<name> --strict` (or `/plugin-development:validate`)
5. Commit your changes (`git commit -m 'Add amazing plugin'`)
6. Push to the branch (`git push origin feature/amazing-plugin`)
7. Open a Pull Request

## Acknowledgments

Built for [Claude Code](https://claude.com/claude-code) by [Anthropic](https://www.anthropic.com/).

## License

MIT License. See [LICENSE](LICENSE) for details.

## Resources

- [Claude Code documentation](https://code.claude.com/docs/en/overview)
- [Anthropic Discord](https://discord.com/invite/anthropic): community support
- [Claude Code GitHub](https://github.com/anthropics/claude-code): official repository
