# hello-world

A minimal example plugin: one command that greets the user. Use it to see how a plugin is laid out and how its commands are named.

## Usage

```
/hello-world:hello
/hello-world:hello Alice
```

Plugin commands are namespaced by the plugin name: `commands/hello.md` in the `hello-world` plugin runs as `/hello-world:hello` ([Commands](https://code.claude.com/docs/en/plugins/components#commands)).

## Install

From the root of this repository:

```
/plugin marketplace add ./
/plugin install hello-world@my-team-plugin-marketplace
```

Replace `my-team-plugin-marketplace` with the `name` in `.claude-plugin/marketplace.json` if you renamed it. To try it without installing: `claude --plugin-dir ./plugins/hello-world`.

## Layout

```
hello-world/
├── .claude-plugin/
│   └── plugin.json      # name, version, description, author
├── commands/
│   └── hello.md         # the /hello-world:hello command
└── README.md
```

`commands/` is the older form of plugin commands and still works. For new plugins, prefer a skill: `skills/hello/SKILL.md` runs as the same `/hello-world:hello` and can also bundle supporting files ([Create a plugin](https://code.claude.com/docs/en/plugins/create#create-your-first-plugin)). See `plugins/plugin-development` for a toolkit that scaffolds skills-first plugins.

## Make your own

1. Copy this directory and rename it (kebab-case; the name is permanent once published).
2. Update `.claude-plugin/plugin.json`.
3. Add skills under `skills/<name>/SKILL.md`.
4. Add an entry to `.claude-plugin/marketplace.json` whose `name` matches `plugin.json`.
5. Run `claude plugin validate ./plugins/<your-plugin>`.

## Learn more

- [Plugins overview](https://code.claude.com/docs/en/plugins/overview)
- [Create a plugin](https://code.claude.com/docs/en/plugins/create)
- [Plugin components](https://code.claude.com/docs/en/plugins/components)
- [Plugin manifest reference](https://code.claude.com/docs/en/plugins/manifest-reference)
- [Create a marketplace](https://code.claude.com/docs/en/plugins/create-marketplace)

## License

MIT
