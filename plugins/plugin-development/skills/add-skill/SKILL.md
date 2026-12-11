---
description: Add a skill (skills/[name]/SKILL.md) to a plugin, as a user-triggered action or as knowledge Claude loads when relevant
argument-hint: "<skill-name> \"<what it does and when to use it>\" [--plugin=<plugin-name>]"
disable-model-invocation: true
---

# Add a skill

Create `skills/$0/SKILL.md` in a plugin. Skills are the preferred way to add both user-invoked actions and knowledge; `commands/` is the older form (https://code.claude.com/docs/en/plugins/components#commands).

Arguments: `$0` is the skill name, `$1` the description. The full argument string is: $ARGUMENTS

Field reference: `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/schemas/skill-agent-frontmatter.md`. Template: `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/templates/skill-template.md`.

## 1. Find the plugin

- If `--plugin=<name>` was given and the current directory has `.claude-plugin/marketplace.json`, use the entry with that name (its `source` directory).
- Else, if the current directory has `.claude-plugin/plugin.json`, use the current directory.
- Else, if exactly one subdirectory of `plugins/` is a plugin, ask whether to use it; otherwise list the plugins and ask.
- If no plugin is found, suggest `/plugin-development:init` and stop.

## 2. Check the name

- Missing name or description: ask for them.
- The folder name becomes the command: `/<plugin-name>:$0` (https://code.claude.com/docs/en/skills#how-a-skill-gets-its-command-name).
- Use kebab-case. Avoid control, zero-width, private-use and bidi characters, `<`, `>`, and blanks other than one space between words (https://code.claude.com/docs/en/skills#characters-a-skill-name-cant-hold).
- If `skills/$0/` already exists, stop and ask whether to edit it instead.
- If the plugin's manifest sets a `skills` key, the default `skills/` folder is still scanned (`skills` adds to it), so creating the skill there is fine.
- If the plugin has a `SKILL.md` at its root and no `skills/` folder, that root skill loads only while neither `skills/` nor a `skills` key exists, so creating `skills/$0/` would make it disappear (https://code.claude.com/docs/en/plugins/components#skills). Before writing, ask which fix to apply: add `"skills": "."` to `plugin.json` (`"."` names the plugin root and adds to the default scan, so both load: https://code.claude.com/docs/en/plugins/manifest-reference#fields), or move the root skill into `skills/<its-name>/` with its supporting files.

## 3. Ask how it should be invoked

| Kind | Frontmatter | Use for |
| :- | :- | :- |
| Action the user triggers | `disable-model-invocation: true` | Side effects: deploy, commit, send, write files. Claude won't run it on its own, and its description stays out of context |
| Knowledge Claude applies (default) | none | Conventions, procedures, reference Claude should load when relevant |
| Background knowledge only | `user-invocable: false` | Context that isn't a meaningful command for users |

Source: https://code.claude.com/docs/en/skills#control-who-invokes-a-skill

Also ask whether it takes arguments (add `argument-hint`) and whether it should run as an isolated subagent (`context: fork`, only for skills with an explicit task).

## 4. Write `skills/$0/SKILL.md`

Start from the skill template and keep only the fields chosen:

```markdown
---
description: >-
  $1
argument-hint: "[...]"              # only if it takes arguments
disable-model-invocation: true      # only for actions
---

# <Title>

<What Claude should do, as numbered steps. Use \$ARGUMENTS, or \$0, \$1, ... (0-based) for arguments.>
```

Rules for the content:

- `description` says what the skill does and when to use it, key use case first. `description` plus `when_to_use` is cut at 1,536 characters in the skill listing (https://code.claude.com/docs/en/skills#frontmatter-reference).
- Don't set `name` unless the user wants a command name different from the folder name; it also claims the bare `/name`.
- Keep `SKILL.md` under 500 lines. Put long reference material in sibling files and say in `SKILL.md` when to read each one (https://code.claude.com/docs/en/skills#add-supporting-files).
- Reference bundled scripts through the `CLAUDE_SKILL_DIR` variable in `${...}` form (a dollar sign and braces around the name), in double quotes, followed by `/scripts/<file>`. It is substituted inline when the skill loads, not set in the Bash environment. (This skill names it bare because its own body is substituted too.)
- `allowed-tools` only pre-approves tools; it doesn't restrict them. Use `disallowed-tools` to remove tools.
- A rule that must hold every time belongs in a hook, not a skill (https://code.claude.com/docs/en/plugins/components#skills).

## 5. Validate and report

Run `claude plugin validate <plugin-dir>`, then report:

```
Created skills/$0/SKILL.md  ->  /<plugin-name>:$0

Next:
  1. Fill in the steps in SKILL.md
  2. claude --plugin-dir <plugin-dir>   (or /reload-plugins in a running session)
  3. Try /<plugin-name>:$0, and for model-invocable skills a natural request that should trigger it
```
