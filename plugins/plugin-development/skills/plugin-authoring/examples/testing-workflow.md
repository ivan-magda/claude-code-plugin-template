# Testing workflow

The local loop for developing a plugin: validate, load, reload, inspect, and measure. Each step links to the docs section it comes from.

## 1. Validate

```bash
claude plugin validate ./my-plugin            # a plugin directory
claude plugin validate .                      # a marketplace root: checks marketplace.json and its entries
claude plugin validate ./my-plugin --strict   # also fail on warnings (use in CI)
```

It checks the manifest, the frontmatter of every skill, agent, and command file, and the hooks files. Exit `0` means `Validation passed`. Inside a session, `/plugin validate <path>` does the same. [cli-reference#plugin-validate](https://code.claude.com/docs/en/plugins/cli-reference#plugin-validate)

A marketplace-root run doesn't open the skill, agent, and command files of every plugin, so validate each plugin directory too. [cli-reference#validate-a-directory](https://code.claude.com/docs/en/plugins/cli-reference#validate-a-directory)

## 2. Load for one session

```bash
claude --plugin-dir ./my-plugin
claude --plugin-dir ./plugin-a --plugin-dir ./plugin-b   # repeatable
```

`--plugin-dir` takes a plugin root, the folder with `.claude-plugin/plugin.json` and `skills/`. Pointed at a marketplace root, it loads nothing under `plugins/` and shows no error. Newer versions also accept a folder of plugins (v2.1.265+). [create#test-and-debug](https://code.claude.com/docs/en/plugins/create#test-and-debug), [cli-reference#flags-that-load-a-plugin-for-one-session](https://code.claude.com/docs/en/plugins/cli-reference#flags-that-load-a-plugin-for-one-session)

The directory loads in place, so your edits are what runs. [loading#in-place-and-copied-plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins)

## 3. Edit and reload

After changing files on disk, run in the session:

```
/reload-plugins
```

It prints a `Reloaded:` line with counts, plus an error count if something failed. Then run the skill (`/my-plugin:<skill>`) or check the **Installed** tab in `/plugin`. [cli-reference#reload-plugins](https://code.claude.com/docs/en/plugins/cli-reference#reload-plugins)

## 4. Inspect what loaded

| Where | Shows |
| :- | :- |
| `/plugin` → **Installed** | The plugin and the components found |
| `/plugin` → **Errors** | What failed to load and why, e.g. `commands path not found: <path>` |
| `claude --plugin-dir ./my-plugin plugin list` (shell) | Session-only plugins with `Status: ✔ loaded` or the load error |
| `/mcp` | MCP server status |
| `claude --debug`, log at `~/.claude/debug/<session-id>.txt` | Hook matching and execution, skill parse errors |

Sources: [create#test-and-debug](https://code.claude.com/docs/en/plugins/create#test-and-debug), [hooks#debug-hooks](https://code.claude.com/docs/en/hooks#debug-hooks)

### Test hooks

1. Run the script by hand with a sample payload: `echo '{"tool_name":"Write","tool_input":{"file_path":"/tmp/x"}}' | ./scripts/my-hook.sh; echo "exit=$?"`. Payload fields per event: [../schemas/hooks-schema.md](../schemas/hooks-schema.md).
2. Start `claude --debug --plugin-dir ./my-plugin`, trigger the event (for `PostToolUse` on `Write|Edit`, ask Claude to edit a file), then read the debug log.
3. A hook that exits 0 with no output shows nothing in the transcript; confirm it ran from the log or from its side effects. [components#hooks](https://code.claude.com/docs/en/plugins/components#hooks)

### Test `userConfig`

`--plugin-dir` and `claude plugin install` don't open the configuration dialog. Run `/plugin configure <plugin-name>` in the session. [create#the-userconfig-dialog-never-appears](https://code.claude.com/docs/en/plugins/create#the-userconfig-dialog-never-appears)

## 5. Test the install path with a local marketplace

`--plugin-dir` skips the marketplace. Before release, install the way users will:

```bash
claude plugin validate .                                  # from the marketplace root
claude plugin marketplace add ./path/to/marketplace-root
claude plugin install my-plugin@my-marketplace
```

Or inside a session: `/plugin marketplace add ./path/to/marketplace-root`, then `/plugin install my-plugin@my-marketplace`. [cli-reference#plugin-marketplace-add](https://code.claude.com/docs/en/plugins/cli-reference#plugin-marketplace-add), [cli-reference#plugin-install](https://code.claude.com/docs/en/plugins/cli-reference#plugin-install)

Relative-path plugins in a marketplace added from a local path also load in place: edits apply at the next session start or `/reload-plugins`, with no reinstall and no version bump. Plugins from git or URL sources are copied to a cache and need a version change to update. [loading#in-place-and-copied-plugins](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins)

What to check here that `--plugin-dir` can't show: files referenced outside the plugin directory, entry/manifest name mismatches, and `dependencies`. [troubleshooting#files-the-plugin-references-outside-its-directory-arent-found](https://code.claude.com/docs/en/plugins/troubleshooting#files-the-plugin-references-outside-its-directory-arent-found)

Clean up only what the test added. Removing a marketplace uninstalls every plugin installed from it, and uninstalling deletes a plugin's saved options and data, so skip these if the marketplace or plugin was there before ([cli-reference#plugin-marketplace-remove](https://code.claude.com/docs/en/plugins/cli-reference#plugin-marketplace-remove)):

```bash
claude plugin uninstall my-plugin@my-marketplace
claude plugin marketplace remove my-marketplace
```

## 6. Measure behavior with evals

A plugin can load cleanly and still not steer Claude. `claude plugin eval` (v2.1.269+) runs cases with and without the plugin and scores the difference. [plugin-evals#create-your-first-eval-suite](https://code.claude.com/docs/en/plugin-evals#create-your-first-eval-suite)

```bash
cd my-plugin
claude plugin eval init                                   # Claude interviews you and writes cases under evals/
claude plugin eval .                                      # each case: 3 runs with the plugin, 3 without
claude plugin eval . --case <case-name> --runs 1 --ablation none   # quick single-arm iteration
```

- A case is a directory under `evals/` with `prompt.md` (frontmatter: run limits such as `max_turns`, `allowed_tools`; body: the prompt) and at least one grader in `graders/<name>.md`. [plugin-evals#eval-suite-reference](https://code.claude.com/docs/en/plugin-evals#eval-suite-reference)
- To check that a skill fires on natural phrasing, add a `tool_used` grader with `tool: Skill` and an `input_match` regex on the skill name. A `Δ` near zero with that grader failing usually means the `description` needs work.
- Runs use your credentials and count against usage. Add `evals/results/` to `.gitignore`. [plugin-evals#requirements](https://code.claude.com/docs/en/plugin-evals#requirements)

## Checklist

```
[ ] claude plugin validate --strict passes for the plugin (and the marketplace root)
[ ] Loads with --plugin-dir; /plugin shows no Errors
[ ] Every skill runs by /<plugin>:<skill>; model-invocable ones trigger on natural phrasing
[ ] Hooks fire (debug log) and their scripts are executable
[ ] MCP servers show as connected in /mcp
[ ] Installs from a local marketplace and still works (no paths outside the plugin)
[ ] Eval suite, if any, shows a positive delta
```

## Sources

- https://code.claude.com/docs/en/plugins/create
- https://code.claude.com/docs/en/plugins/cli-reference
- https://code.claude.com/docs/en/plugins/loading
- https://code.claude.com/docs/en/plugins/troubleshooting
- https://code.claude.com/docs/en/plugins/components
- https://code.claude.com/docs/en/hooks
- https://code.claude.com/docs/en/plugin-evals
