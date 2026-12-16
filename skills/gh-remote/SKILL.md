---
name: gh-remote
description: Adds remote control to any agent through GitHub comments
allowed-tools: Bash(gh *)
argument-hint: "[issue-url|pr-url] [trigger-header] [interval] [gh-user-handle]"
---

# gh-remote

TODO: Instructions Claude follows when this skill is invoked.

## Requirements

gh CLI installed and authenticated with GitHub

## Assumptions

If this agent offers the `/loop [interval] [prompt]` directive use it when referred in the rest of these instructions.
If it hasn't it, whenever it is referred below, instruct the agent to run `[prompt]` at [interval] periods. 

## Input

- `issue-url|pr-url`: URL of the GitHub issue or pull request whose comments are used to control the agent.
- `trigger-header`: The header that triggers the agent's action in the comments. e.g: `Agent do:`
- `interval`: [Optional, default: 1m] How often to check the issue or pull request for new comments (e.g. `30s`, `1m`, `5m`). Shorter intervals for faster agent responses at the cost of more frequent agent prompts and its associated token usage.
- `gh-user-handle`: [Optional, default: the user authenticated in `gh`] GitHub handle of the user whose comments are treated as instructions. Comments from anyone else are ignored.

## Steps

When invoked:

If the issue or pr url is not passed, fail. Otherwise, continue.
If the trigger-header is not passed, fail. Otherwise, continue.

Otherwise, the agent sets a timer that repeat at each [interval] to check the issue or pull request for new comments from the specified GitHub user, at each interval do:

1. Scan for comments from `gh-user-handle` that contain the `trigger-header`.
2. For each matching comment, extract the content following the `trigger-header` and treat it as the instruction for the agent to execute.
3. Post any response to that command as a comment on the same issue or pull request, always referencing the previous comment related to the instruction. If no previous reponses, the comment that trigger the action.
