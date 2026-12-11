---
description: What this command does and when to use it
argument-hint: "[arg1] [arg2]"
# disable-model-invocation: true   # set if the command has side effects; otherwise Claude may run it on its own
# allowed-tools: Bash(npm test *)  # pre-approves these while the command runs; does NOT restrict other tools
---

<!--
OLDER FORM. Flat command files in commands/ still work, but new plugins should use skills/<name>/SKILL.md
(templates/skill-template.md). A skill is invoked the same way and can also bundle supporting files.
To convert later: move commands/<name>.md to skills/<name>/SKILL.md; the command name stays the same.

Save as commands/<command-name>.md -> /<plugin-name>:<command-name>. Subfolders add segments:
commands/db/migrate.md -> /<plugin-name>:db:migrate.
Command files accept the skill frontmatter fields except `name` and `paths`.
Reference: schemas/skill-agent-frontmatter.md
  https://code.claude.com/docs/en/plugins/components#commands
Delete this comment and every commented-out line you don't use.
-->

# Command title

[What Claude should accomplish when the user runs this command.]

## Steps

1. [First action. Use $ARGUMENTS for the full argument string, or $0, $1, ... for positional arguments]
2. [Next action]
3. [What to report back]

## Rules

- [Constraint or edge case]
