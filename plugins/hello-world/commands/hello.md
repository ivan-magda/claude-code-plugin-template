---
description: Greet the user with a friendly, personalized message
argument-hint: "[name]"
disable-model-invocation: true
---

# Hello command

Greet the user warmly. This is a demonstration command from the hello-world example plugin.

## Instructions

1. If the user provided a name ($ARGUMENTS), greet them by name, for example "Hello, Alice!"
2. If no name was provided, use a friendly generic greeting, for example "Hello there!"
3. Then explain in one or two sentences that this is an example plugin, and that plugins can add skills, agents, hooks, MCP and LSP servers, and more to Claude Code.
4. Keep the tone warm and brief.

## Example

`/hello-world:hello World`:

```
Hello, World!

This greeting comes from the hello-world example plugin. Plugins package skills, agents, hooks, MCP servers, and more so a team can install them in one step.
```
