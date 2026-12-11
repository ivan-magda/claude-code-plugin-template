# Example: a simple plugin

A complete, minimal plugin with one user-triggered skill and one skill Claude applies on its own. It passes `claude plugin validate` as written.

## Layout

```text
greeting-tools/
├── .claude-plugin/
│   └── plugin.json
├── skills/
│   ├── greet/
│   │   └── SKILL.md          # /greeting-tools:greet  (user-triggered)
│   └── tone-guide/
│       └── SKILL.md          # loaded by Claude when relevant
└── README.md
```

Only `plugin.json` goes inside `.claude-plugin/`; `skills/` sits at the plugin root. [create#plugin-layout](https://code.claude.com/docs/en/plugins/create#plugin-layout)

## `.claude-plugin/plugin.json`

```json
{
  "name": "greeting-tools",
  "version": "0.1.0",
  "description": "Greet people in a consistent team voice",
  "author": {
    "name": "Your Name"
  },
  "license": "MIT",
  "keywords": ["greeting", "example"]
}
```

`name` is the only required field. `version`, `description`, and `author` are set because `claude plugin validate` warns when they're missing. No `skills` key: the default `skills/` folder is scanned automatically. [manifest-reference#fields](https://code.claude.com/docs/en/plugins/manifest-reference#fields)

## `skills/greet/SKILL.md`

```markdown
---
description: Greet someone by name in the team's voice. Use when the user asks to greet or welcome a person.
argument-hint: "[name]"
disable-model-invocation: true
---

Greet $ARGUMENTS warmly in one or two sentences.

- If no name was given, ask for one.
- Follow the tone rules in the tone-guide skill.
```

- The folder name `greet` becomes `/greeting-tools:greet`. [skills#how-a-skill-gets-its-command-name](https://code.claude.com/docs/en/skills#how-a-skill-gets-its-command-name)
- `disable-model-invocation: true` makes it a user-triggered action: Claude won't run it unprompted, and its description doesn't take up context every turn. [skills#control-who-invokes-a-skill](https://code.claude.com/docs/en/skills#control-who-invokes-a-skill)
- `$ARGUMENTS` is replaced with whatever the user typed after the command. [skills#available-string-substitutions](https://code.claude.com/docs/en/skills#available-string-substitutions)

## `skills/tone-guide/SKILL.md`

```markdown
---
description: Team voice for greetings, welcome messages, and introductions. Use when writing any greeting or welcome text.
user-invocable: false
---

- Friendly, not effusive. No exclamation marks in a row.
- Use the person's name once.
- Keep it under 40 words.
```

`user-invocable: false` hides it from the `/` menu; Claude still loads it when a request matches the description. [skills#control-who-invokes-a-skill](https://code.claude.com/docs/en/skills#control-who-invokes-a-skill)

## `README.md`

````markdown
# greeting-tools

Greets people in a consistent team voice.

## Install

```
/plugin marketplace add your-org/your-marketplace
/plugin install greeting-tools@your-marketplace
```

## Use

`/greeting-tools:greet Alice`
````

`claude plugin validate` gives advice on the README's install line. [cli-reference#advice-on-the-readme](https://code.claude.com/docs/en/plugins/cli-reference#advice-on-the-readme)

## Try it

```bash
claude plugin validate ./greeting-tools
claude --plugin-dir ./greeting-tools
```

Then in the session: `/greeting-tools:greet Alice`. After editing a file, run `/reload-plugins`. [create#test-and-debug](https://code.claude.com/docs/en/plugins/create#test-and-debug)

## Add it to a marketplace

In the marketplace repo's `.claude-plugin/marketplace.json`:

```json
{
  "name": "your-marketplace",
  "owner": { "name": "Your Team" },
  "plugins": [
    {
      "name": "greeting-tools",
      "source": "./plugins/greeting-tools",
      "description": "Greet people in a consistent team voice"
    }
  ]
}
```

The entry `name` matches the manifest `name`; a relative `source` starts with `./`. Fields and source types: [../schemas/marketplace-schema.md](../schemas/marketplace-schema.md). The full local test loop: [testing-workflow.md](testing-workflow.md).

## What this example shows

- Skills, not `commands/`, for new work: `commands/` is the older form. [components#commands](https://code.claude.com/docs/en/plugins/components#commands)
- One action skill (`disable-model-invocation: true`) and one knowledge skill (`user-invocable: false`).
- No manifest path keys: default folders are discovered automatically.
- Validate first, then load with `--plugin-dir`.

## Sources

- https://code.claude.com/docs/en/plugins/create
- https://code.claude.com/docs/en/plugins/components
- https://code.claude.com/docs/en/plugins/manifest-reference
- https://code.claude.com/docs/en/plugins/cli-reference
- https://code.claude.com/docs/en/skills
