---
description: Validate a plugin or marketplace with claude plugin validate, then run extra checks the official validator doesn't cover
argument-hint: "[path] [--strict]"
allowed-tools: Bash(claude plugin validate *)
---

# Validate a plugin or marketplace

Target: `$0` if given, else the current directory. The full argument string is: $ARGUMENTS

This skill only reads and reports. Don't change files unless the user asks for fixes afterwards.

## 1. Find what to validate

- If the target has `.claude-plugin/marketplace.json`, it is a marketplace root. Validate the root, then each plugin entry with a relative `source` (a marketplace run doesn't open every plugin's skill, agent, and command files: https://code.claude.com/docs/en/plugins/cli-reference#validate-a-directory).
- Else, if it has `.claude-plugin/plugin.json`, skills, agents, commands, or hooks, it is a plugin root (the manifest is optional).
- Else, say what you looked for and stop.

## 2. Run the official validator

For each target directory:

```bash
claude plugin validate <dir>            # add --strict if the user passed --strict
```

It checks the manifest (or marketplace file), the frontmatter of every skill, agent, and command file, and the hooks files. Exit `0`: passed (possibly with warnings). Exit `1`: errors (with `--strict`, warnings too). Exit `2`: the validator itself failed, for example on an unreadable path (https://code.claude.com/docs/en/plugins/cli-reference#plugin-validate). Look up any error message in https://code.claude.com/docs/en/plugins/troubleshooting#claude-plugin-validate-reports-errors.

If the `claude` CLI isn't on `PATH`, say so, check that every JSON file parses with `jq empty <file>`, and continue with step 3.

## 3. Extra checks

Read the files and check what the official validator doesn't. For details, read the reference files under `${CLAUDE_PLUGIN_ROOT}/skills/plugin-authoring/`.

**Layout**

- Only `plugin.json` is inside `.claude-plugin/`; `skills/`, `agents/`, `commands/`, `hooks/` are at the plugin root (https://code.claude.com/docs/en/plugins/create#plugin-layout).
- No root `CLAUDE.md` meant as instructions: plugins don't load it (https://code.claude.com/docs/en/plugins/components#skills).
- Manifest path keys: if `commands`, `agents`, `outputStyles`, or `workflows` is set while the default folder also has files, those files are not loaded unless the folder is listed too. `agents` entries must be `.md` files (https://code.claude.com/docs/en/plugins/manifest-reference#how-each-key-combines-with-its-default-location).
- No paths that leave the plugin (`..`, symlinks out of the root): they break after install (https://code.claude.com/docs/en/plugins/loading#paths-that-escape-the-plugin-directory).

**Skills and commands**

- Each skill folder has a `SKILL.md`; a root-level `SKILL.md` isn't checked by the validator, so read its frontmatter yourself.
- Each skill has a `description` that says what it does and when to use it.
- Frontmatter field names match the reference exactly; misspelled fields are silently ignored (https://code.claude.com/docs/en/skills#frontmatter-reference).
- Command files don't use `name` or `paths`.
- Side-effecting skills and commands set `disable-model-invocation: true`.
- `\$1` and the other positional placeholders are 0-based: a file that uses `\$1` for its first argument is wrong (https://code.claude.com/docs/en/skills#available-string-substitutions).

**Agents**

- `name` and `description` present; `name` has no `:`.
- No `permissionMode`, `hooks`, `mcpServers`, or `initialPrompt`: plugin agents ignore them (https://code.claude.com/docs/en/plugins/components#frontmatter-fields-in-plugin-agents).

**Hooks**

- Every script a hook references exists and is executable (`test -x`).
- Shell-form commands quote the plugin-root path, and scripts are referenced through that placeholder rather than relative paths (https://code.claude.com/docs/en/plugins/manifest-reference#quoting-and-path-separators).
- Event names match the documented events exactly (case-sensitive).
- Scripts that read JSON guard against a missing `jq`, and blocking hooks exit `2` (exit `1` doesn't block) (https://code.claude.com/docs/en/hooks#exit-code-output).

**Marketplace (if any)**

- Each entry `name` equals the plugin's `plugin.json` `name` (https://code.claude.com/docs/en/plugins/create-marketplace#keep-the-entry-name-and-the-manifest-name-the-same).
- `version` isn't set in both the entry and `plugin.json` (https://code.claude.com/docs/en/plugins/host-marketplace#release-a-new-version).
- Relative `source` values start with `./`.

**Release readiness**

- `version`, `description`, `author` set (or `version` omitted on purpose to track commits).
- `README.md` at the plugin root with an install line.

## 4. Report

```
Validating <dir>

Official validator: PASSED | PASSED WITH WARNINGS | FAILED (exit <n>)
  <errors and warnings, verbatim>

Extra checks:
  Errors (will break loading or behavior):
    - <file:line> <problem> -> <fix> (<doc link>)
  Warnings (likely mistakes):
    - ...
  Notes:
    - ...

Next: <fix the errors | /plugin-development:test-local | ready to release>
```

Offer to fix the errors; make changes only after the user agrees.
