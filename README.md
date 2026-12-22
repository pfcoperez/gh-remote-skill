# gh-remote

An agent skill that adds remote control to any coding agent through GitHub comments.

Leave an agent session running on your machine, point it at an issue or pull request, and drive it from anywhere GitHub works: your phone, another computer, the PR page you are already reviewing. Comments that start with a trigger header are run as prompts in that session, and the results come back as comments linked to the one that asked for them.

```mermaid
flowchart LR
    User(["👤<br/>User"])
    GH["GitHub issue or PR"]
    subgraph Server
        Agent["Agent session<br/>with gh-remote"]
    end
    Effects["Effects"]

    User -- "1. Comment: remote-agent-7: run the tests" --> GH
    GH -- "2. New comment found by the periodic check" --> Agent
    Server -- "3. Runs the comment as a prompt" --> Effects
    Agent -- "4. 👀 reaction, then the response as a linked comment" --> GH
    GH -- "5. Notification and response" --> User
```

```
you    remote-agent-7: Run the tests added or changed in this PR in the local dev env. Post the results of each test suite as a comment in this PR.
agent  > In reply to https://github.com/org/repo/pull/1#issuecomment-123
       @you
       ## Test results in the local dev env ...
```

<img width="2092" height="531" alt="image" src="https://github.com/user-attachments/assets/34321f67-1935-4ae3-8a57-6cd91e2ec009" />
<img width="1183" height="620" alt="image" src="https://github.com/user-attachments/assets/5e12871f-e852-4cda-b0b5-5469f3627845" />


## Installation

With the [skills CLI](https://www.npmjs.com/package/skills) (Node.js >= 22.20), which detects the agents you have installed and lets you pick the targets:

```bash
npx skills add <owner>/gh-remote
```

It installs into the current project by default. Useful variations:

```bash
# For all your projects
npx skills add <owner>/gh-remote -g

# For specific agents
npx skills add <owner>/gh-remote -a claude-code
npx skills add <owner>/gh-remote -a codex -a cursor -a gemini-cli -a github-copilot -a opencode

# Try it without installing
npx skills use <owner>/gh-remote@gh-remote --agent claude-code
```

Keep it up to date with `npx skills update gh-remote` and remove it with `npx skills remove gh-remote`.

### Manual installation

The skill is a single folder, `skills/gh-remote`. Copy it into your agent's skills directory:

| Agent | Project | Global |
|---|---|---|
| Claude Code | `.claude/skills/` | `~/.claude/skills/` |
| Codex | `.agents/skills/` | `~/.agents/skills/` |
| Cursor | `.agents/skills/` | `~/.cursor/skills/` |
| Gemini CLI | `.agents/skills/` | `~/.gemini/skills/` |
| GitHub Copilot | `.agents/skills/` | `~/.copilot/skills/` |
| OpenCode | `.agents/skills/` | `~/.config/opencode/skills/` |

See the [full list of supported agents](https://github.com/vercel-labs/skills/blob/main/docs/agents.md) for the rest.

## Prerequisites

- An AI coding agent with [Agent Skills](https://agentskills.io) support and a shell (`bash`, for the bundled wait script).
- [GitHub CLI (`gh`)](https://cli.github.com/) installed and authenticated (`gh auth login`), with permission to comment on the target repository.
- A session that stays open: the agent only reacts to comments while it is running (tmux is a good way of making this happen).

## Skills

### gh-remote

Watches an issue or pull request for comments from one user that start with a trigger header, runs the rest of each comment as a prompt in the current session, and replies with the results on the same thread.

#### Usage

```
/gh-remote <issue-url|pr-url> <trigger-header> [interval] [gh-user-handle]
```

In agents without slash commands for skills, ask for it in plain words: *"Use the gh-remote skill on https://github.com/org/repo/pull/1 with the trigger header remote-agent-7:"*.

⚠️ The skill instructs the agent to obey commands posted in comments from a concrete users but LLMs are not deterministic, to guarantee safety, use private repositories ⚠️
📝 The repository serving as communication channel doesn't need to be the same the agent is contributing too. Private ad-hoc repositories used only for communication work for communication for as long the agent is running in a host with gh cli logged with an user that has access to the repository.  

#### Arguments

| Argument | Default | Description |
|---|---|---|
| **Issue or PR URL** | Required | The thread whose comments control the agent |
| **Trigger header** | Required | Text a comment must start with to be run, e.g. `remote-agent-7:` (quote it if it has spaces) |
| **Interval** | `1m` | How often to check for new comments. Shorter is more responsive and makes more GitHub API requests |
| **GitHub user handle** | The user authenticated in `gh` | The only user whose comments are run |

#### Examples

```
/gh-remote https://github.com/org/repo/pull/1 remote-agent-7:
/gh-remote https://github.com/org/repo/pull/1 remote-agent-7: 30s
/gh-remote https://github.com/org/repo/issues/7 "Agent do:" 5m octocat
```

Then comment on the thread:

```
remote-agent-7: Rebase this branch on main and summarize the conflicts you had to resolve.
```

#### How it works

- **Trigger**: a comment counts only if it was written by the chosen user, after the skill started, and starts with the trigger header (case and leading whitespace are ignored). Inline review comments are not watched.
- **Acknowledgement**: the agent reacts with 👀 as soon as it takes an instruction, which also guarantees it runs only once.
- **Responses**: results are posted as comments. Each one starts with a link to the previous comment about the same instruction, so the first response points at your comment and later ones chain back to it. Every response mentions you, so GitHub notifies you when it arrives.
- **Stopping**: comment `<trigger-header> stop`, or stop it from the session.
- **Checking**: the agent waits in the shell with `scripts/gh-remote-wait.sh`, which polls the thread and returns only when an instruction is pending, so idle time uses no tokens.

#### Security

Whoever can write as the chosen GitHub user can run prompts on your machine, with everything the agent session is allowed to do there.

- Comments from any other user are ignored, and the author is taken from the GitHub API, not from the comment text.
- Actions that would need your confirmation in the session are asked for in a reply and wait for a confirming comment.
- Responses are visible to everyone who can see the thread, so mind what you ask the agent to post, especially on public repositories.
- The skill pre-approves `gh` commands in agents that honour `allowed-tools`. Everything else follows the permission settings of the session it runs in.
