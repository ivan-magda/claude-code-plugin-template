---
description: Add a flat command file (commands/[name].md, the older form of skills) to a plugin. Prefer add-skill for new work
argument-hint: "<command-name> \"<description>\" [--plugin=<plugin-name>]"
disable-model-invocation: true
---

# Add a command (older form)

Create `commands/$0.md` in a plugin.

Arguments: `$0` is the command name, `$1` the description. The full argument string is: $ARGUMENTS

## 0. Offer a skill first

Command files still work, but the docs call them the older form of skills and recommend `skills/` for new plugins: a skill runs by the same `/plugin:name` command and can also bundle supporting files (https://code.claude.com/docs/en/plugins/components#commands, https://code.claude.com/docs/en/skills#extend-claude-with-skills).

Ask the user: create a skill instead with `/plugin-development:add-skill $0 "$1"`? Continue here only if they want a flat command file, for example to match a plugin that already uses `commands/`.

## 1. Find the plugin

Same rules as `/plugin-development:add-skill`: `--plugin=<name>` from a marketplace root, else the current directory if it has `.claude-plugin/plugin.json`, else ask. If none is found, suggest `/plugin-development:init` and stop.

## 2. Check the name and location

- The file name becomes the command: `commands/$0.md` runs as `/<plugin-name>:$0`. A subfolder adds a segment: `commands/db/migrate.md` runs as `/<plugin-name>:db:migrate` (https://code.claude.com/docs/en/plugins/components#commands).
- Use kebab-case, and avoid the characters a skill name can't hold (https://code.claude.com/docs/en/skills#characters-a-skill-name-cant-hold).
- If `commands/$0.md` or `skills/$0/` exists, stop and ask.
- If `plugin.json` sets a `commands` key, the default `commands/` folder is NOT scanned: that key replaces it. Either add the file under a listed path, or tell the user to add `"./commands/"` to the list (https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location).

## 3. Write `commands/$0.md`

Start from `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/templates/command-template.md`:

```markdown
---
description: >-
  $1
argument-hint: "[...]"              # only if it takes arguments
disable-model-invocation: true      # if it has side effects
---

# <Title>

<Numbered steps for Claude. Use \$ARGUMENTS, or \$0, \$1, ... (0-based) for arguments.>
```

- Command files accept the skill frontmatter fields except `name` and `paths` (https://code.claude.com/docs/en/skills#frontmatter-reference).
- Claude can invoke a command on its own unless it sets `disable-model-invocation: true`. Set it for anything with side effects.
- `\$1` is the second argument, not the first: placeholders are 0-based (https://code.claude.com/docs/en/skills#available-string-substitutions).

## 4. Validate and report

Run `claude plugin validate <plugin-dir>`, then report:

```
Created commands/$0.md  ->  /<plugin-name>:$0
To convert it to a skill later: move it to skills/$0/SKILL.md (the command name stays the same).
Next: /reload-plugins (or claude --plugin-dir <plugin-dir>), then run /<plugin-name>:$0
```
