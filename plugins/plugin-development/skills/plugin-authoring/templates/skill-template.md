---
description: WHAT this skill does, then WHEN to use it. Put the key use case first and use the words users actually type.
# when_to_use: Extra trigger phrases or example requests. Counts toward the same 1,536-character listing cap as description.
# argument-hint: "[target] [options]"
# disable-model-invocation: true   # set for side-effecting actions (deploy, commit, send): only the user runs it
# user-invocable: false            # set for background knowledge: hidden from the / menu, Claude still loads it
# allowed-tools: Bash(git status *) Read   # pre-approves these while the skill runs; does NOT restrict other tools
# disallowed-tools: AskUserQuestion        # removes tools while the skill is active
# context: fork                    # run as a subagent with no conversation history (needs an explicit task)
# agent: Explore                   # subagent type for context: fork
---

<!--
Save as skills/<skill-name>/SKILL.md. The directory name becomes the command: /<plugin-name>:<skill-name>.
Set `name:` only to override that last segment (it also claims the bare /<name> if no other command uses it).
Every field is optional; unknown fields are ignored silently. Full reference:
  schemas/skill-agent-frontmatter.md
  https://code.claude.com/docs/en/skills#frontmatter-reference
Keep this file under 500 lines. Move detail into sibling files and link them below.
Delete this comment and every commented-out line you don't use.
-->

# Skill title

One or two sentences on what Claude should accomplish when this skill runs.

## Steps

1. Read or check: [what to look at first]
2. Do: [the main action; reference bundled scripts as `"${CLAUDE_SKILL_DIR}/scripts/<script>.sh"`]
3. Report: [what to tell the user, and in what shape]

Arguments: `$ARGUMENTS` is the full argument string; `$0`, `$1`, ... are positional (shell-style quoting).

## Rules

- [Constraint Claude must follow]
- [What to do when information is missing]

## Reference files

- [reference.md](reference.md): [what it contains and when to read it]
