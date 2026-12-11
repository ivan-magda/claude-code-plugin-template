---
description: Load a plugin locally for testing, with --plugin-dir for quick iteration or a local marketplace to test the real install path
argument-hint: "[plugin-path] [--marketplace]"
disable-model-invocation: true
---

# Test a plugin locally

Target: `$0` if given, else the current directory. The full argument string is: $ARGUMENTS

The full loop, with sources, is in `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/examples/testing-workflow.md`.

## 1. Validate first

Run `claude plugin validate <plugin-dir>`. If it fails, show the errors, suggest `/plugin-development:validate` for a full report, and stop.

## 2. Pick the mode

| Mode | When | How |
| :- | :- | :- |
| Session-only (default) | Iterating on skills, agents, hooks | `claude --plugin-dir <plugin-dir>` |
| Local marketplace (`--marketplace`) | Before a release: tests install, entry/manifest names, files outside the plugin, dependencies | `claude plugin marketplace add <marketplace-root>` then `claude plugin install <plugin>@<marketplace>` |

`--plugin-dir` takes the plugin root (the folder with `.claude-plugin/plugin.json` and `skills/`), not a marketplace root; pointed at a marketplace root it loads nothing and shows no error (https://code.claude.com/docs/en/plugins/create#test-and-debug).

## 3a. Session-only

Tell the user to start a new session from their shell (this skill can't restart the current session):

```bash
claude --plugin-dir <plugin-dir>
```

It can be repeated for several plugins. The directory loads in place, so edits on disk take effect after `/reload-plugins` in that session (https://code.claude.com/docs/en/plugins/cli-reference#flags-that-load-a-plugin-for-one-session, https://code.claude.com/docs/en/plugins/cli-reference#reload-plugins).

## 3b. Local marketplace

1. Find the marketplace root: the nearest parent with `.claude-plugin/marketplace.json`. If none exists, offer to create a minimal one next to the plugin:

   ```json
   {
     "name": "local-dev",
     "owner": { "name": "<user>" },
     "plugins": [
       { "name": "<plugin-name>", "source": "./<relative-path-to-plugin>" }
     ]
   }
   ```

   The entry `name` must equal the plugin's manifest `name`, and `source` starts with `./` (https://code.claude.com/docs/en/plugins/marketplace-reference#plugin-entries).

2. Validate the marketplace: `claude plugin validate <marketplace-root>`.

3. Record what already exists, so cleanup only undoes what this test adds: run `claude plugin marketplace list` and `claude plugin list`. Removing a marketplace uninstalls every plugin installed from it, and uninstalling deletes a plugin's saved options and data (https://code.claude.com/docs/en/plugins/cli-reference#plugin-marketplace-remove, https://code.claude.com/docs/en/plugins/cli-reference#what-an-uninstall-deletes-and-keeps).

4. Give the user these commands (shell), or the `/plugin marketplace add` and `/plugin install` equivalents in a session. Skip each one that step 3 shows is already done:

   ```bash
   claude plugin marketplace add <marketplace-root>
   claude plugin install <plugin-name>@<marketplace-name>
   ```

   (https://code.claude.com/docs/en/plugins/cli-reference#plugin-marketplace-add, https://code.claude.com/docs/en/plugins/cli-reference#plugin-install)

Relative-path plugins in a marketplace added from a local path load in place: edits apply at the next session start or `/reload-plugins`, without reinstalling or bumping `version` (https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins).

## 4. What to try in the session

- `/reload-plugins` prints a `Reloaded:` line; an error count means something failed.
- `/plugin`: **Installed** shows the components found; **Errors** shows what failed and why.
- Run each skill as `/<plugin-name>:<skill>`; for model-invocable skills, also try a natural request that should trigger it.
- Hooks: start with `claude --debug` and read the log (https://code.claude.com/docs/en/hooks#debug-hooks).
- MCP servers: `/mcp`.
- `userConfig`: run `/plugin configure <plugin-name>`; `--plugin-dir` doesn't open the dialog.

## 5. Report

```
Validated: <plugin-dir> (passed | warnings)
Mode: session-only | local marketplace <name>

Run:
  <the exact shell command(s)>

Then in the session:
  /<plugin-name>:<skill>      try each skill
  /plugin                     check Installed and Errors
  /reload-plugins             after each edit

Clean up (marketplace mode; list only what this test added in step 4):
  claude plugin uninstall <plugin-name>@<marketplace-name>   # only if it wasn't installed before
  claude plugin marketplace remove <marketplace-name>        # only if the marketplace wasn't added before
```

If the marketplace or plugin existed before the test, leave it out of the cleanup list and say why.
