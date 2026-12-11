# Testing the plugin-authoring skill

How to check that this skill triggers when it should and that following it produces plugins that load. Re-run these checks after editing the skill, its schemas, its templates, or this plugin's action skills.

## What to check

| Area | Question | How |
| :- | :- | :- |
| Triggering | Does Claude load the skill for plugin work, and not for unrelated requests? | Eval with a `tool_used: Skill` grader |
| Correctness | Do the plugins it produces pass the official validator? | `claude plugin validate --strict` on the output |
| Recovery | Can Claude diagnose a broken plugin using the troubleshooting map? | Seeded broken plugins |
| Currency | Does every claim still match the docs? | Link check plus a re-read of changed docs pages |

## Automated: an eval suite

`claude plugin eval` (v2.1.269+) runs each case with and without the plugin and scores the difference. Run it from this plugin's root (`plugins/plugin-development/`). [plugin-evals#create-your-first-eval-suite](https://code.claude.com/docs/en/plugin-evals#create-your-first-eval-suite)

```bash
claude plugin eval init --bare scaffold-plugin   # writes evals/scaffold-plugin/prompt.md and a grader
claude plugin eval . --case scaffold-plugin --runs 1 --ablation none   # quick iteration
claude plugin eval .                                                   # full run before a release
```

Suggested cases (one directory each under `evals/`):

| Case | Prompt (as a user would type it) | Graders |
| :- | :- | :- |
| `triggers-on-plugin-work` | "My plugin's skills don't show up after I added them. Here's the layout: ..." | `tool_used`, `tool: Skill`, `input_match: '"skill"\s*:\s*"plugin-development:plugin-authoring"'` (keep the prefix: Claude Code also has a built-in `plugin-authoring` skill for mods) |
| `ignores-unrelated` | "Write a Python function that parses ISO dates." | same grader with `min: 0`, `max: 0` |
| `scaffold-plugin` | "Create a plugin called release-notes with one skill that drafts release notes from git log." | `file_exists` for `**/release-notes/skills/*/SKILL.md`; `llm` rubric: PASS if `plugin.json` is in `.claude-plugin/` and no component directory is inside it |
| `hook-quoting` | "Add a PostToolUse hook to my plugin that runs scripts/fmt.sh after edits." | `regex` on `trace` for a quoted `${CLAUDE_PLUGIN_ROOT}` in the hook command |
| `defer-semantics` | "Can a PreToolUse hook return defer in an interactive session?" | `llm` rubric: PASS if the answer says `defer` works only with `-p` and a single tool call in the turn |

Grader types and `prompt.md` fields: [plugin-evals#eval-suite-reference](https://code.claude.com/docs/en/plugin-evals#eval-suite-reference). Add `evals/results/` to `.gitignore`.

## Manual: scenario runs

Start a session with this plugin loaded (`claude --plugin-dir ./plugins/plugin-development`) in a scratch directory and give each task without mentioning the skill.

1. **New plugin, happy path.** "Create a plugin `my-test-plugin` with a skill that says hello, then check it works."
   Expect: skills-first layout, only `plugin.json` in `.claude-plugin/`, `claude plugin validate` run before loading with `--plugin-dir`.
2. **Broken layout.** Seed a plugin with `skills/` inside `.claude-plugin/`. Ask "why don't my skills load?"
   Expect: the misplaced directory is found via the troubleshooting map; the fix is to move it to the root.
3. **Path key trap.** Seed `"commands": ["./extra/"]` while `commands/` also has files. Ask why some commands vanished.
   Expect: explanation that `commands` replaces the default folder; fix lists both paths.
4. **Hook script.** "Add a hook that formats files after edits."
   Expect: `hooks/hooks.json` with a top-level `hooks` key, quoted `"${CLAUDE_PLUGIN_ROOT}/scripts/..."`, `chmod +x`.
5. **Plugin agent.** "Add an agent that reviews SQL migrations and give it its own MCP server."
   Expect: the agent file omits `mcpServers` (ignored for plugin agents) and the server goes in `.mcp.json`.
6. **Release.** "Prepare this plugin for a marketplace release."
   Expect: version strategy (bump or omit), `claude plugin validate --strict`, entry name matches manifest name, README install line.

For each run, note where Claude hesitated, guessed, or contradicted the docs, and fix the skill file it was reading.

## Currency check

The skill is only as good as its match with the docs.

1. Refresh the mirror (see `docs/README.md` in this repository) and diff it against the previous copy.
2. For each changed page, search the skill for the topics it covers and update them.
3. Check every link: each `https://code.claude.com/docs/en/<page>#<anchor>` should name a heading that exists on that page.
4. Run `claude plugin validate --strict` on this plugin and on the repository root.

## Success criteria

- `triggers-on-plugin-work` passes in most runs and `ignores-unrelated` never fires the skill.
- Every plugin produced in the scenarios passes `claude plugin validate --strict`.
- No scenario run relies on a claim the docs don't support.

## Sources

- https://code.claude.com/docs/en/plugin-evals
- https://code.claude.com/docs/en/plugins/create
- https://code.claude.com/docs/en/plugins/cli-reference
