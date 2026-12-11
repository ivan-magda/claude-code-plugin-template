# Skill, command, and agent frontmatter

Reference for the YAML frontmatter of the three Markdown component types a plugin ships: skills (`skills/<name>/SKILL.md`), command files (`commands/<name>.md`, the older form of skills), and subagents (`agents/<name>.md`). Covers field tables, what plugin agents ignore, command names and namespacing, argument substitution, dynamic context, invocation control, and the permission modes and tool names these fields take.

Covered elsewhere:

- `plugin.json` keys that move these files (`skills`, `commands` incl. the inline object map, `agents`) and the full path-variable table: [plugin-manifest.md](plugin-manifest.md)
- Hook event names, handler fields, and JSON I/O (the format the `hooks` field uses): [hooks-schema.md](hooks-schema.md)
- Output-style frontmatter and other components: [other-components.md](other-components.md)
- Naming advice (as opposed to hard rules): [../best-practices/naming-conventions.md](../best-practices/naming-conventions.md)

## At a glance

| Component | File | Field-name style | Required fields | Invoked as |
| :- | :- | :- | :- | :- |
| Skill | `skills/<dir>/SKILL.md` | lowercase-hyphenated, except `when_to_use` | none (`description` recommended) | `/<plugin>:<dir>`, or by Claude through the Skill tool |
| Command (older form) | `commands/<file>.md` | same as skills | none | `/<plugin>:<file>`; subfolders add segments |
| Agent | `agents/<file>.md` | camelCase (`maxTurns`, `disallowedTools`) | `name`, `description` | delegated by Claude; `@agent-<plugin>:<name>`; `claude --agent <plugin>:<name>` |

Commands are the older format. Skills supersede them for new work, run by name the same way, and can carry supporting files. `commands/` still loads. [components#commands](https://code.claude.com/docs/en/plugins/components#commands)

## Rules shared by all three

- Frontmatter is YAML between `---` markers. It's read only when the opening `---` is the file's first line. Otherwise the whole file is treated as content. [skills#frontmatter-reference](https://code.claude.com/docs/en/skills#frontmatter-reference), [sub-agents#subagent-files-claude-code-skips](https://code.claude.com/docs/en/sub-agents#subagent-files-claude-code-skips)
- Field names must match exactly. An unrecognized or misspelled field is ignored with no error. For agents, `claude --debug` logs `does not recognize or apply` for a misspelled top-level field (v2.1.296+). [skills#frontmatter-reference](https://code.claude.com/docs/en/skills#frontmatter-reference), [sub-agents#frontmatter-reference](https://code.claude.com/docs/en/sub-agents#frontmatter-reference)
- What happens when the YAML doesn't parse:
  - Skill: it still loads with no fields set. `/name` works, but Claude can't match on the description. [skills#skill-not-triggering](https://code.claude.com/docs/en/skills#skill-not-triggering)
  - Plugin agent: it still loads with every field ignored, named after its file, with the description `Agent from <plugin> plugin`. [components#frontmatter-fields-in-plugin-agents](https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents)
- Skill boolean fields accept `true`/`false` and also `yes`, `no`, `on`, `off`, `1`, `0` in any letter case. [skills#frontmatter-reference](https://code.claude.com/docs/en/skills#frontmatter-reference)
- `claude plugin validate <plugin-dir>` reports a skill, agent, or command file with `No frontmatter block found` or `YAML frontmatter failed to parse: <error>`. `No frontmatter block found` is a warning, so it fails the run only with `--strict`. [troubleshooting#claude-plugin-validate-reports-errors](https://code.claude.com/docs/en/plugins/troubleshooting#claude-plugin-validate-reports-errors)

Tip: quote string values that start with `[`, `{`, `*`, `&`, `!`, or `>` (for example `argument-hint: "[issue-number]"`) so any YAML parser reads them as plain strings.

## Skill frontmatter (`SKILL.md`)

All fields are optional. Source for the whole table: [skills#frontmatter-reference](https://code.claude.com/docs/en/skills#frontmatter-reference).

| Field | Type | Required | Default / allowed | Notes |
| :- | :- | :- | :- | :- |
| `name` | string | No | directory name | Sets the last segment of the command name. See [Naming and namespacing](#naming-and-namespacing). Not accepted in command files |
| `description` | string | Recommended | first non-empty line of the body | What the skill does and when to use it. Claude uses it to decide when to load the skill. Put the key use case first: `description` + `when_to_use` is cut at 1,536 characters in the skill listing (setting `skillListingMaxDescChars`). `<` and `>` display as `&lt;`/`&gt;`, so write `[branch]` instead |
| `when_to_use` | string | No | none | Trigger phrases or example requests. Appended to `description` in the listing and counts toward the 1,536 cap. Spelled with underscores |
| `argument-hint` | string | No | none | Autocomplete hint, e.g. `[issue-number]` or `[filename] [format]` |
| `arguments` | space-separated string or YAML list | No | none | Names for `$name` placeholders, mapped to argument positions in order |
| `disable-model-invocation` | boolean | No | `false` | `true`: Claude can't load the skill on its own, and its description isn't in context. Also blocks preloading into subagents and running from a session-scoped scheduled task. Use it for side effects (deploy, commit, send) |
| `user-invocable` | boolean | No | `true` | `false`: hidden from the `/` menu, and typing `/name` doesn't run it. Claude can still invoke it. Use it for background knowledge |
| `allowed-tools` | space- or comma-separated string, or YAML list, in permission-rule syntax | No | none | Tools Claude may use without a prompt once the skill is invoked. Doesn't restrict other tools. See [Tool fields](#tool-fields) |
| `disallowed-tools` | same as `allowed-tools` | No | none | Tools removed from Claude's pool while the skill is active, e.g. `AskUserQuestion` for a background loop. In the main conversation, the removal applies during the turn in which the skill is invoked. Can't remove `EndConversation` while any other tool remains. To block tools everywhere, users add deny rules |
| `model` | any `/model` value, or `inherit` | No | session model | Applies to the turn when the user runs `/name`. When Claude invokes the skill, the session keeps its model. With `context: fork`, it is the forked subagent's model |
| `effort` | `low`, `medium`, `high`, `xhigh`, `max` (depends on model) | No | session effort | Effort for the rest of the current turn. Doesn't override `CLAUDE_CODE_EFFORT_LEVEL`. With `context: fork`, sets the fork's effort |
| `context` | `fork` | No | unset (runs inline) | Run the skill in a new subagent. See [Run a skill in a subagent](#run-a-skill-in-a-subagent-context-fork) |
| `agent` | subagent type: `Explore`, `Plan`, `general-purpose`, or a custom subagent | No | `general-purpose` | Only with `context: fork` |
| `background` | boolean | No | `true` | Only with `context: fork`. `false` waits for the result in the invoking turn |
| `hooks` | map keyed by hook event | No | none | Skill-scoped hooks. See [Hooks in frontmatter](#hooks-in-frontmatter) |
| `paths` | comma-separated string or YAML list of globs | No | none | Files that activate the skill, in [path-specific rules](https://code.claude.com/docs/en/memory#path-specific-rules) format, relative to the user's primary working directory. Not accepted in command files |
| `shell` | `bash` or `powershell` | No | `bash`, or `powershell` on Windows without Git Bash | Shell for `` !`cmd` `` and ` ```! ` blocks |
| `metadata` | map | No | none | Free-form data for your own tooling. Claude Code ignores it and drops a non-map value. Don't reuse field names such as `paths` as keys |
| `license` | string | No | none | Agent Skills spec field. Accepted, not acted on |
| `compatibility` | string, max 500 characters | No | none | Agent Skills spec field. Accepted, not acted on |

The docs' example:

```yaml
---
name: my-skill
description: What this skill does
disable-model-invocation: true
allowed-tools: Read Grep
---

Your skill instructions here...
```

Body guidance from the docs:

- Keep the body concise. Once loaded, it stays in context across turns and isn't re-read from disk. [skills#types-of-skill-content](https://code.claude.com/docs/en/skills#types-of-skill-content), [skills#skill-content-lifecycle](https://code.claude.com/docs/en/skills#skill-content-lifecycle)
- Put the most important instructions near the top. After compaction only the first 5,000 tokens of each re-attached skill are kept, within a shared 25,000-token budget. [skills#skill-content-lifecycle](https://code.claude.com/docs/en/skills#skill-content-lifecycle)
- Keep `SKILL.md` under 500 lines. Move detail into supporting files in the skill directory and link them from `SKILL.md`, saying what each contains. Scripts there are executed, not loaded. [skills#add-supporting-files](https://code.claude.com/docs/en/skills#add-supporting-files)
- Triggers belong in `description`/`when_to_use` (and `paths`). The body loads only after invocation. [skills#control-who-invokes-a-skill](https://code.claude.com/docs/en/skills#control-who-invokes-a-skill)
- A rule that must hold every time belongs in a hook, not a skill. [components#skills](https://code.claude.com/docs/en/plugins/components#skills)
- A plugin-root `CLAUDE.md` isn't loaded. Write plugin instructions as a skill. [components#skills](https://code.claude.com/docs/en/plugins/components#skills)

### Portability outside Claude Code

Claude Code, including plugin skills, accepts every field above. claude.ai uploads, the Skills API, and `package_skill.py` accept only `name`, `description`, `license`, `compatibility`, `metadata`, and `allowed-tools`. Any other key there is a hard error (`Unexpected key(s) in SKILL.md frontmatter: ...`). Body features such as `!` injection don't work outside Claude Code. [skills#using-skill-frontmatter-outside-claude-code](https://code.claude.com/docs/en/skills#using-skill-frontmatter-outside-claude-code)

## Command-file frontmatter (`commands/*.md`, older form)

- Same fields as skills except `name` and `paths`. [skills#frontmatter-reference](https://code.claude.com/docs/en/skills#frontmatter-reference), [skills#choose-where-skills-load](https://code.claude.com/docs/en/skills#choose-where-skills-load)
- The command name comes only from the file path (see [Naming and namespacing](#naming-and-namespacing)).
- A command file can't carry supporting files. To add some, convert it: `commands/deploy.md` becomes `skills/deploy/SKILL.md`, and the command name stays the same. [skills#extend-claude-with-skills](https://code.claude.com/docs/en/skills#extend-claude-with-skills)
- Claude can invoke commands on its own. Add `disable-model-invocation: true` to one that has side effects. [skills#extend-claude-with-skills](https://code.claude.com/docs/en/skills#extend-claude-with-skills)
- Commands can also be declared inline in `plugin.json` with the `commands` object map, whose keys are camelCase (`argumentHint`, `allowedTools`). Setting `commands` replaces the `commands/` scan. See [plugin-manifest.md](plugin-manifest.md) and [manifest-reference#commands](https://code.claude.com/docs/en/plugins/manifest-reference#commands).

Note: the plugin components page says "Command files take the same frontmatter as skills" without the `name`/`paths` exception. The skills page states the exception. Don't put `name` or `paths` in command files. If you need either, write a skill. [components#commands](https://code.claude.com/docs/en/plugins/components#commands)

## Agent frontmatter (`agents/*.md`)

The body becomes the subagent's system prompt. The subagent gets it plus basic environment details (such as the working directory), not the Claude Code system prompt. Write the body as instructions to the agent ("You are a ... When invoked, ..."). Claude decides when to delegate from `description` and the request, not from the body. [sub-agents#write-subagent-files](https://code.claude.com/docs/en/sub-agents#write-subagent-files), [sub-agents#understand-automatic-delegation](https://code.claude.com/docs/en/sub-agents#understand-automatic-delegation)

The "Plugin" column follows [components#frontmatter-fields-in-plugin-agents](https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents). The other columns follow [sub-agents#frontmatter-reference](https://code.claude.com/docs/en/sub-agents#frontmatter-reference).

| Field | Type | Required | Default / allowed | Plugin | Notes |
| :- | :- | :- | :- | :- | :- |
| `name` | string, max 256 chars, no `:`, can't start with `-` | Yes | none | Supported | Unique ID. Filename needn't match. Hooks see it as `agent_type`. In a plugin, a missing name or one over 256 chars falls back to the file name |
| `description` | string | Yes | none | Supported | When Claude should delegate. Add phrases like "use proactively" to encourage delegation. Startup warning if all subagent descriptions together pass 15,000 tokens |
| `tools` | comma-separated string or YAML list | No | every tool available to subagents | Supported | Allowlist. Accepts `mcp__<server>__*`. If no entry resolves, the subagent usually fails to launch. Use `skills`, not `Skill`, to preload skills |
| `disallowedTools` | same as `tools` | No | none | Supported | Applied before `tools`. A tool in both is removed. An entry with a specifier (`Bash(git push *)`) still removes the whole tool |
| `model` | `sonnet`, `opus`, `haiku`, `fable`, a full model ID (e.g. `claude-opus-5-5`), or `inherit` | No | see order below | Supported | Order: per-invocation `model` parameter, then this field, then `CLAUDE_CODE_SUBAGENT_MODEL`, then the parent's model. [sub-agents#choose-a-model](https://code.claude.com/docs/en/sub-agents#choose-a-model) |
| `effort` | `low`, `medium`, `high`, `xhigh`, `max` (depends on model) | No | session effort | Supported | Doesn't override `CLAUDE_CODE_EFFORT_LEVEL` |
| `maxTurns` | integer | No | not stated | Supported | At the limit, output is returned marked partial (v2.1.246+) and can be resumed |
| `autoCompactWindow` | integer >= `100000` | No | inherited | Supported | Lowers this subagent's auto-compact window. v2.1.296+ |
| `skills` | list of skill names | No | none | Supported | Full content of up to the first 32 distinct names is injected at startup. Doesn't limit Skill-tool access. Can't preload `disable-model-invocation: true` skills. Missing skills are skipped with a debug warning. [sub-agents#preload-skills-into-subagents](https://code.claude.com/docs/en/sub-agents#preload-skills-into-subagents) |
| `memory` | `user`, `project`, `local` | No | none | Supported | Persistent directory under `agent-memory/<name>/`. Adds Read, Write, Edit. No effect when auto memory is off. Docs recommend `project`. [sub-agents#enable-persistent-memory](https://code.claude.com/docs/en/sub-agents#enable-persistent-memory) |
| `background` | boolean | No | custom subagents already start in the background | Supported | `true` keeps it in the background even when Claude asks to wait |
| `omitClaudeMd` | boolean | No | not stated | Supported | Start without user/project/local CLAUDE.md. v2.1.271+ |
| `isolation` | `worktree` | No | none | Supported (`"worktree"` only) | Runs in a temporary git worktree branched from the default branch |
| `color` | `red`, `blue`, `green`, `yellow`, `purple`, `orange`, `pink`, `cyan` | No | none | Supported | Display color in the task list and transcript |
| `experimental` | map; only key `cacheTtl`: `5m` or `1h` | No | none | `cacheTtl` supported | Prompt-cache TTL for this subagent. v2.1.248+. Write it nested, not top-level |
| `permissionMode` | see [Permission modes](#permission-modes-permissionmode) | No | inherits the main conversation's mode | **Ignored** | Users can copy the agent into `.claude/agents/` if they need it |
| `hooks` | hooks map | No | none | **Ignored** | Ship hooks in `hooks/hooks.json` instead |
| `mcpServers` | list of server names or inline configs | No | none | **Ignored** | Ship servers in `.mcp.json` instead |
| `initialPrompt` | string | No | none | **Ignored** | Only used when the agent runs as the main session agent |

Plugin hooks and MCP servers apply whenever the plugin is enabled, not only inside the subagent. [sub-agents#choose-the-subagent-scope](https://code.claude.com/docs/en/sub-agents#choose-the-subagent-scope)

The docs' plugin agent example:

```markdown
---
name: security-reviewer
description: Reviews code changes for security issues. Use after edits to authentication or input handling.
model: sonnet
---

You are a security reviewer. Read the changed files and report injection, authentication, and secrets-handling risks.
```

Subagents start in the background by default, and background subagents keep only a reduced built-in tool set. These tools are removed from every subagent, even when listed in `tools`: `AskUserQuestion`, `EnterPlanMode`, `ExitPlanMode` (unless `permissionMode` is `plan`), `EndConversation`, `ScheduleWakeup`, `WaitForMcpServers`, `Workflow`, `propose_skills`, and `Agent` at the depth limit. Don't design a plugin agent that needs them. [sub-agents#available-tools](https://code.claude.com/docs/en/sub-agents#available-tools)

## Naming and namespacing

Every plugin component is namespaced by the plugin's manifest `name`. [manifest-reference#name](https://code.claude.com/docs/en/plugins/manifest-reference#name)

| Source file in plugin `my-plugin` | Resulting name | Source |
| :- | :- | :- |
| `skills/review/SKILL.md` | `/my-plugin:review` | [skills#how-a-skill-gets-its-command-name](https://code.claude.com/docs/en/skills#how-a-skill-gets-its-command-name) |
| `skills/review/SKILL.md` with `name: fancy` | `/my-plugin:fancy` (bare `/fancy` also works unless another command uses it) | same |
| `skills/review/SKILL.md` with `name: my-plugin:fancy` | `/my-plugin:fancy`, not double-prefixed on v2.1.246+ | same |
| `SKILL.md` at the plugin root (no `skills/` dir and no `skills` key) | `/my-plugin:<name>`. Set `name`: without it, a marketplace install names the skill after its cache directory | [components#skills](https://code.claude.com/docs/en/plugins/components#skills) |
| `commands/deploy.md` | `/my-plugin:deploy` | [components#commands](https://code.claude.com/docs/en/plugins/components#commands) |
| `commands/db/migrate.md` | `/my-plugin:db:migrate` | same |
| `agents/security-reviewer.md` (`name: security-reviewer`) | `my-plugin:security-reviewer`; mention as `@agent-my-plugin:security-reviewer` | [components#agents](https://code.claude.com/docs/en/plugins/components#agents) |
| `agents/review/security.md` | `my-plugin:review:security` (with `name: audit`: `my-plugin:review:audit`) | [components#organize-agents-in-subfolders](https://code.claude.com/docs/en/plugins/components#organize-agents-in-subfolders) |
| `./custom/review/security.md` listed in manifest `agents` | `my-plugin:security` (no subfolder segments) | same |

Name rules and collisions:

- Refused characters in a command name or skill `name`: zero-width or control characters, private-use or unassigned characters, bidi-direction characters, any blank other than one plain space between words, and `<` or `>`. In a plugin, such characters in a `skills/` folder name become hyphens in the command name. A frontmatter `name` containing them isn't shown and can't be typed. Search `claude --debug` output for `[names]`. [skills#characters-a-skill-name-cant-hold](https://code.claude.com/docs/en/skills#characters-a-skill-name-cant-hold)
- The Claude Code docs set no length limit and no lowercase-only rule for skill names. Kebab-case is a convention ([naming-conventions.md](../best-practices/naming-conventions.md)). The plugin `name` itself has hard rules: [plugin-manifest.md](plugin-manifest.md).
- Agent `name`: at most 256 characters, no `:` (reserved for plugin-scoped IDs), can't start with `-`. [sub-agents#frontmatter-reference](https://code.claude.com/docs/en/sub-agents#frontmatter-reference)
- A plugin skill and a user/project skill with the same name both load, because the plugin one is namespaced. [skills#resolve-skills-that-share-a-name](https://code.claude.com/docs/en/skills#resolve-skills-that-share-a-name)
- Plugin agents have the lowest priority (5). A managed, `--agents`, project, or user agent with the same name wins. [sub-agents#choose-the-subagent-scope](https://code.claude.com/docs/en/sub-agents#choose-the-subagent-scope)
- `claude --agent security-reviewer` finds a plugin agent by bare name. Use the scoped name (`my-plugin:security-reviewer`, with any subfolder segments) when plugins collide. [sub-agents#invoke-subagents-explicitly](https://code.claude.com/docs/en/sub-agents#invoke-subagents-explicitly)
- `SubagentStart`/`SubagentStop` matchers see the scoped ID. Anchor it: `^my-plugin:db-agent$`. [sub-agents#project-level-hooks-for-subagent-events](https://code.claude.com/docs/en/sub-agents#project-level-hooks-for-subagent-events)
- In non-interactive sessions, a plugin skill named `help` or `feedback` keeps its bare command. Other terminal-only built-in names stay reserved. [skills#how-a-skill-gets-its-command-name](https://code.claude.com/docs/en/skills#how-a-skill-gets-its-command-name)
- `anthropic-skills` is reserved for synced skills outside plugins. A plugin with that name still loads. [skills#names-reserved-for-synced-skills](https://code.claude.com/docs/en/skills#names-reserved-for-synced-skills)
- Users can't hide plugin skills with the `skillOverrides` setting. They manage them through `/plugin`. [skills#override-skill-visibility-from-settings](https://code.claude.com/docs/en/skills#override-skill-visibility-from-settings)

## Invocation control

| Frontmatter | User can invoke | Claude can invoke | Description in context |
| :- | :- | :- | :- |
| (default) | Yes | Yes | Yes |
| `disable-model-invocation: true` | Yes | Not on its own | No |
| `user-invocable: false` | No | Yes | Yes |

Source: [skills#control-who-invokes-a-skill](https://code.claude.com/docs/en/skills#control-who-invokes-a-skill)

- With `disable-model-invocation: true`, Claude Code blocks a Claude-initiated call unless the user's message contains `/name` as a separate word with no punctuation attached. `/name` at the start of a message runs the skill directly. Later in the message, it only gives Claude permission to run it. [skills#where-you-write-the-skills-name](https://code.claude.com/docs/en/skills#where-you-write-the-skills-name)
- `user-invocable: false` doesn't stop Claude. To block Claude, use `disable-model-invocation: true`. [skills#restrict-claudes-skill-access](https://code.claude.com/docs/en/skills#restrict-claudes-skill-access)
- Users control skills with permission rules: `Skill` (all), `Skill(name)` (exact), `Skill(name *)` (prefix with arguments), and `Skill(skill:<name>)` (deny by any of the skill's names). [skills#restrict-claudes-skill-access](https://code.claude.com/docs/en/skills#restrict-claudes-skill-access)
- Skill not triggering: check that `description` uses the words people say, isn't truncated, and that `disable-model-invocation` isn't set. Triggering too often: make `description` narrower, or set `disable-model-invocation: true`. [skills#skill-not-triggering](https://code.claude.com/docs/en/skills#skill-not-triggering), [skills#skill-triggers-too-often](https://code.claude.com/docs/en/skills#skill-triggers-too-often), [troubleshooting#skill-loads-but-claude-never-invokes-the-skill](https://code.claude.com/docs/en/plugins/troubleshooting#skill-loads-but-claude-never-invokes-the-skill)

## Arguments and substitutions

Substituted in skill content (and in command content, which takes the same syntax). Source: [skills#available-string-substitutions](https://code.claude.com/docs/en/skills#available-string-substitutions).

| Placeholder | Expands to |
| :- | :- |
| `$ARGUMENTS` | Full argument string as typed. If no placeholder receives an argument, Claude Code appends `ARGUMENTS: <value>` to the content |
| `$ARGUMENTS[N]` | Argument at 0-based index `N` |
| `$N` | Shorthand for `$ARGUMENTS[N]`: `$0` is the first argument, `$1` the second |
| `$name` | Named argument declared in `arguments` (`arguments: [issue, branch]` gives `$issue`, `$branch`) |
| `${CLAUDE_SESSION_ID}` | Current session ID |
| `${CLAUDE_EFFORT}` | Current effort level |
| `${CLAUDE_SKILL_DIR}` | Directory holding this `SKILL.md`. In a plugin, that's the skill's subdirectory, not the plugin root |
| `${CLAUDE_PROJECT_DIR}` | Project root |
| `${CLAUDE_PLUGIN_ROOT}` | Plugin install directory. Changes on every update, so don't write state there. Plugin skills only |
| `${CLAUDE_PLUGIN_DATA}` | Plugin data directory that survives updates. Plugin skills only |
| `${user_config.KEY}` | A saved [`userConfig`](plugin-manifest.md) value. Substituted in skill and agent content, non-sensitive values only. A sensitive value becomes a placeholder. [manifest-reference#reference-a-saved-value](https://code.claude.com/docs/en/plugins/manifest-reference#reference-a-saved-value) |

Rules:

- Indexed arguments use shell-style quoting: `/my-skill "hello world" second` gives `$0` = `hello world`. [skills#available-string-substitutions](https://code.claude.com/docs/en/skills#available-string-substitutions)
- A missing indexed argument (`$2` with one argument) stays literal. A missing named argument expands to an empty string. [skills#pass-arguments-to-skills](https://code.claude.com/docs/en/skills#pass-arguments-to-skills)
- Argument values are inserted literally and not re-expanded. `${CLAUDE_*}` variables are still replaced afterwards.
- Escape a literal `$` before a digit, `ARGUMENTS`, or a declared name with one backslash: `\$1.00`. The backslash doesn't stop `${CLAUDE_*}` substitution.
- `${CLAUDE_SKILL_DIR}`, `${CLAUDE_PROJECT_DIR}`, and (in plugin skills) `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_PLUGIN_DATA}` are also substituted inside Bash rules in `allowed-tools`. Using the same variable in the body and the rule lets a skill run a bundled script without a prompt.
- The path variables aren't in the environment of commands Claude runs through the Bash tool. Write `${...}` in the Markdown so Claude Code substitutes the path inline. [manifest-reference#where-each-variable-resolves](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)
- Agent bodies: the manifest reference lists `${CLAUDE_PLUGIN_ROOT}`, `${CLAUDE_PLUGIN_DATA}`, and `${CLAUDE_PROJECT_DIR}` as resolving anywhere in skill, command, and agent Markdown bodies. [manifest-reference#where-each-variable-resolves](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves)

Bundled-script pattern, adapted from the docs:

```yaml
---
description: Render a chart from a CSV file. Use when the user asks to chart or plot CSV data.
argument-hint: "[csv-file]"
allowed-tools: Bash("${CLAUDE_SKILL_DIR}/scripts/render.sh" *)
---

Run `"${CLAUDE_SKILL_DIR}/scripts/render.sh" $ARGUMENTS` to render the chart.
```

## Dynamic context injection

`` !`command` `` (at line start or after whitespace) and fenced ` ```! ` blocks run before the content reaches Claude. Their output replaces the placeholder once and isn't re-scanned. [skills#inject-dynamic-context](https://code.claude.com/docs/en/skills#inject-dynamic-context)

- Commands run in the session's current working directory, which moves with `cd`. Use `${CLAUDE_SKILL_DIR}`, `${CLAUDE_PLUGIN_ROOT}`, or `${CLAUDE_PROJECT_DIR}` for stable paths. Each command has the Bash tool's 2-minute default timeout. With bash, stderr is merged into stdout. [skills#how-injected-commands-run](https://code.claude.com/docs/en/skills#how-injected-commands-run)
- Any failure aborts the whole invocation (`Shell command failed for pattern "..."`), and Claude never sees the skill. With bash, any non-zero exit counts as a failure, except exit 1 from search and comparison commands. Append `|| true` to a check that exits non-zero on findings. [skills#when-an-injected-command-fails](https://code.claude.com/docs/en/skills#when-an-injected-command-fails)
- Injected commands never prompt. They're checked against permission rules, and a deny match aborts. Outside auto mode, anything other than "allow" aborts, so pre-approve each command in `allowed-tools`. Deny and ask rules still win. [skills#permission-checks-on-injected-commands](https://code.claude.com/docs/en/skills#permission-checks-on-injected-commands)
- `PreToolUse` hooks don't fire for injected commands. The `PreSkillShellCommand` event does (v2.1.332+). See [hooks-schema.md](hooks-schema.md).
- A user or admin can set `disableSkillShellExecution: true`, which replaces each command in plugin skills and commands with `[shell command execution disabled by policy]`. Write skills that still make sense when that happens. [skills#inject-dynamic-context](https://code.claude.com/docs/en/skills#inject-dynamic-context)

## Run a skill in a subagent (`context: fork`)

- `context: fork` starts a new subagent of the `agent` type, with the skill content as its task. It sees no conversation history. Despite the name, it's not a fork of the current conversation. [skills#run-skills-in-a-subagent](https://code.claude.com/docs/en/skills#run-skills-in-a-subagent)
- It runs in the background by default, with the narrower background tool set. Set `background: false` if the steps need other tools or the caller must wait. It always waits with `-p`, in the Agent SDK, and in the VS Code chat panel.
- Background-fork edits sit outside checkpoints: `/rewind` doesn't undo them.
- Only use it for skills with an explicit task. Guideline-only content returns nothing useful.
- `agent: Explore` and `agent: Plan` start without CLAUDE.md and git status, so put everything the task needs in the skill.
- The inverse is an agent's `skills` field: the agent's body is the system prompt, and the skills are preloaded as reference.

```yaml
---
description: Research a topic in the codebase and report findings with file references
context: fork
agent: Explore
---

Research $ARGUMENTS thoroughly:
1. Find relevant files
2. Read and analyze the code
3. Summarize findings with specific file references
```

## Tool fields

| Field | Where | Effect |
| :- | :- | :- |
| `allowed-tools` | skill, command | Pre-approves listed tools after invocation. Other tools stay callable under normal permissions. In the main conversation, the grant clears when the user sends the next message after the invoking turn. In auto mode, the classifier can still block a listed Bash/PowerShell command. [skills#pre-approve-tools-for-a-skill](https://code.claude.com/docs/en/skills#pre-approve-tools-for-a-skill) |
| `disallowed-tools` | skill, command | Removes tools while the skill is active |
| `tools` | agent | Allowlist. Unset means every tool available to subagents |
| `disallowedTools` | agent | Denylist, applied before `tools` |

`allowed-tools` doesn't make a skill read-only. To remove tools, use `disallowed-tools`. Admins can neutralize `allowed-tools` with `allowManagedPermissionRulesOnly`. [skills#when-only-managed-permission-rules-apply](https://code.claude.com/docs/en/skills#when-only-managed-permission-rules-apply)

Rule syntax (`allowed-tools`, and permission settings generally): [tools-reference#configure-tools-with-permission-rules-and-hooks](https://code.claude.com/docs/en/tools-reference#configure-tools-with-permission-rules-and-hooks)

| Rule | Applies to |
| :- | :- |
| `Bash(npm run *)` | Bash, Monitor. Put `*` after the subcommand. `Bash(git log *)` is narrow, `Bash(git *)` allows every git command. `Bash(ls:*)` = `Bash(ls *)` |
| `PowerShell(Get-ChildItem *)` | PowerShell |
| `Read(path)` | Read, Grep, Glob, LSP |
| `Edit(path)` | Edit, Write, NotebookEdit. `Write(path)`, `Glob(path)`, and `Grep(path)` rules are accepted but never match |
| `Skill(deploy *)` | Skill |
| `Agent(Explore)` | Agent |
| `WebFetch(domain:example.com)` | WebFetch |
| `WebSearch`, or any bare tool name | the whole tool |
| `mcp__<server>__*`, `mcp__<server>__<tool>` | MCP tools. A plugin's server takes the scoped form `mcp__plugin_<plugin>_<server>__*` |

Sources: [permissions#wildcard-patterns](https://code.claude.com/docs/en/permissions#wildcard-patterns), [permissions#writepath-globpath-and-greppath-rules-dont-match](https://code.claude.com/docs/en/permissions#writepath-globpath-and-greppath-rules-dont-match), [permissions#mcp](https://code.claude.com/docs/en/permissions#mcp)

Agent tool lists use the same names, plus these forms:

- `mcp__github__*` in `tools` grants one server's tools. `mcp__github` or `mcp__*` in `disallowedTools` withholds them. [sub-agents#restrict-which-tools-a-subagent-can-use](https://code.claude.com/docs/en/sub-agents#restrict-which-tools-a-subagent-can-use)
- `Agent(worker, researcher)` restricts spawnable types only when the agent runs as the main thread via `claude --agent`. In a subagent, the type list is ignored. `Task(...)` still works as an alias of `Agent(...)` (renamed in v2.1.63). [sub-agents#restrict-which-subagents-can-be-spawned](https://code.claude.com/docs/en/sub-agents#restrict-which-subagents-can-be-spawned)
- On macOS, Linux, and WSL, `Glob` and `Grep` aren't in the default tool set, and Claude searches with `find`/`grep` through Bash. A subagent gets `Glob`/`Grep` back only when it lists them in `tools` and leaves out `Bash`. So `tools: Read, Grep, Glob` gives a read-only searcher. A list that includes `Bash` searches through Bash and can still change files. [tools-reference#glob-tool-behavior](https://code.claude.com/docs/en/tools-reference#glob-tool-behavior), [sub-agents#restrict-which-tools-a-subagent-can-use](https://code.claude.com/docs/en/sub-agents#restrict-which-tools-a-subagent-can-use)

Hook `matcher` fields use bare tool names, not the `Tool(specifier)` form. [tools-reference#configure-tools-with-permission-rules-and-hooks](https://code.claude.com/docs/en/tools-reference#configure-tools-with-permission-rules-and-hooks)

Canonical built-in tool names (exact strings for rules, tool lists, and matchers): `Agent`, `AskUserQuestion`, `Bash`, `CronCreate`, `CronDelete`, `CronList`, `Edit`, `EnterPlanMode`, `EnterWorktree`, `ExitPlanMode`, `ExitWorktree`, `Glob`, `Grep`, `LSP`, `Monitor`, `NotebookEdit`, `PowerShell`, `Read`, `Skill`, `TaskCreate`, `TaskGet`, `TaskList`, `TaskStop`, `TaskUpdate`, `TodoWrite`, `ToolSearch`, `WebFetch`, `WebSearch`, `Write`. The full list, with permission requirements, is in [tools-reference](https://code.claude.com/docs/en/tools-reference#tools-reference). Display labels can differ from these names, and rules need the canonical name. [permissions#match-all-uses-of-a-tool](https://code.claude.com/docs/en/permissions#match-all-uses-of-a-tool)

## Permission modes (`permissionMode`)

Plugin agents ignore `permissionMode`. This table is for agents users copy into `.claude/agents/`, and for reasoning about how skills behave under each mode. [sub-agents#permission-modes](https://code.claude.com/docs/en/sub-agents#permission-modes), [permission-modes#available-modes](https://code.claude.com/docs/en/permission-modes#available-modes)

| Value | Behavior |
| :- | :- |
| `default` (alias `manual`) | Prompts for permission |
| `acceptEdits` | Auto-accepts file edits and common filesystem commands in the working directories |
| `plan` | Read and propose. No file edits until the plan is approved |
| `auto` | A background classifier reviews actions instead of prompting |
| `dontAsk` | Denies anything that would prompt. Allowed tools still work |
| `bypassPermissions` | Skips prompts, apart from actions no mode auto-approves. A subagent runs in it only when the main conversation does |

When the main conversation is in `bypassPermissions`, `acceptEdits`, or `auto`, the subagent uses that mode and its own `permissionMode` is ignored. Under `plan`, it stays in plan mode. [sub-agents#permission-modes](https://code.claude.com/docs/en/sub-agents#permission-modes)

## Hooks in frontmatter

The `hooks` field uses the settings hook format (event → matcher groups → handlers). For events and handler fields, see [hooks-schema.md](hooks-schema.md). [hooks#hooks-in-skills-and-agents](https://code.claude.com/docs/en/hooks#hooks-in-skills-and-agents)

- Skills: hooks register when the skill is invoked and are removed when the session ends or the user leaves it (`/clear`, `/resume`). `once: true` removes a hook after its first successful run, and it's honored only in skill frontmatter. [hooks#common-fields](https://code.claude.com/docs/en/hooks#common-fields)
- Plugin skills keep their frontmatter hooks when managed `strictPluginOnlyCustomization` locks hooks to plugins. Personal and project skills lose them. Each plugin is its own source, and a source's skills can register at most 1,024 hooks per session, with matchers totalling at most 16,384 characters (v2.1.304+). [hooks#limits-on-skill-hooks](https://code.claude.com/docs/en/hooks#limits-on-skill-hooks)
- Plugin agents: `hooks` is ignored. Put the hooks in the plugin's `hooks/hooks.json`.
- A frontmatter hook doesn't apply to the skill's own injected commands on first load. [skills#permission-checks-on-injected-commands](https://code.claude.com/docs/en/skills#permission-checks-on-injected-commands)

## Check your frontmatter

1. `claude plugin validate <plugin-dir>`: reports missing or unparseable frontmatter in skill, agent, and command files. Add `--strict` to fail on warnings. It doesn't check a `SKILL.md` at the plugin root, and it doesn't flag a misspelled or ignored frontmatter field. [cli-reference#plugin-validate](https://code.claude.com/docs/en/plugins/cli-reference#plugin-validate), [cli-reference#validate-a-directory](https://code.claude.com/docs/en/plugins/cli-reference#validate-a-directory)
2. `claude --debug`: the log shows YAML parse errors, refused names (`[names]`), and unknown agent fields (`does not recognize or apply`). [skills#skill-not-triggering](https://code.claude.com/docs/en/skills#skill-not-triggering), [sub-agents#frontmatter-reference](https://code.claude.com/docs/en/sub-agents#frontmatter-reference)
3. Run `/reload-plugins` after edits to load the changes into the running session. [skills#remove-a-skill](https://code.claude.com/docs/en/skills#remove-a-skill)
4. `claude plugin eval` with a `tool_used: Skill` grader measures how often a description triggers. [skills#skill-not-triggering](https://code.claude.com/docs/en/skills#skill-not-triggering)

The full local test loop is in [../examples/testing-workflow.md](../examples/testing-workflow.md).

## Sources

- https://code.claude.com/docs/en/skills
- https://code.claude.com/docs/en/sub-agents
- https://code.claude.com/docs/en/plugins/components
- https://code.claude.com/docs/en/plugins/manifest-reference
- https://code.claude.com/docs/en/hooks
- https://code.claude.com/docs/en/tools-reference
- https://code.claude.com/docs/en/permissions
- https://code.claude.com/docs/en/permission-modes
- https://code.claude.com/docs/en/plugins/cli-reference
- https://code.claude.com/docs/en/plugins/troubleshooting
