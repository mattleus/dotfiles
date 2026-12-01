# pstack in opencode

pstack skills use Cursor names. In opencode, read this file once per session, then map each Cursor name in a skill with the tables below. `<pstack>` is `~/.local/share/pstack`, the folder that holds `skills/` and `docs/`. If a Cursor field has no row, drop it and say so. Never pass a field or value the tool schema rejects.

This file is managed by `pstack.nix` in the dotfiles repo. Edit it there, not here.

## Tools

| Cursor | opencode |
| --- | --- |
| `Task` | The `task` tool. |
| `AskQuestion` | The `question` tool. |
| Open a todolist, or copy steps into the todolist tool | `todowrite`. |
| Run another pstack skill (`/name` or "the **name** skill") | The `skill` tool with that name. If it refuses, `read` `<pstack>/skills/<name>/SKILL.md` and follow it. |
| `Await` | `task` returns when the subagent finishes. |

## Subagent fields

| Cursor | opencode |
| --- | --- |
| `subagent_type: generalPurpose` | `subagent_type: "general"` |
| `subagent_type: "poteto-agent"`, `"comment-sicko"` | The same names. |
| `readonly: true` | `subagent_type: "explore"`. Also say "do not edit files" in the brief and check `git status` afterward. |
| `readonly: false` | `general` or `poteto-agent`. |
| `environment: "cloud"` | Make a worktree with `git worktree add` and give the worker its path and branch. Never run two workers in one checkout. |
| `environment: "local"` | Omit. |
| `cloud_base_branch: <b>` | Start the worktree from `<b>`. |
| `run_in_background: true` | Omit. Start independent subagents in one message so they run in parallel. |
| `resume` | Pass the earlier `task_id`, only in the cases poteto-mode's Subagents section allows. Otherwise start a fresh one with the earlier report in its brief. |
| `file_attachments` | List the paths in the brief. |
| `model` | `task` takes no model. Pick the agent whose model fits the role, from the Models section. |

## Models

opencode fixes a subagent's model in its agent definition (`opencode.jsonc`), so each role is an agent, not a model value. These lines replace `~/.cursor/rules/pstack-models.mdc`.

```
# defaults: 3
# budget: large (xhigh)
feature, refactoring: poteto-agent
bug-fix: poteto-agent
perf-issue: poteto-agent
hillclimb: poteto-agent
judgment and prose: poteto-agent
arena runners: pstack-opus, pstack-gpt, pstack-kimi
arena cross-judge pool: pstack-gpt, pstack-kimi
swarm workers: pstack-opus
interrogate reviewers: pstack-opus, pstack-gpt, pstack-kimi
```

| Agent | Model |
| --- | --- |
| `poteto-agent` | Claude Opus 5.5, `xhigh` |
| `pstack-opus` | Claude Opus 5.5, `high` |
| `pstack-gpt` | GPT-6.2 Sol, `high` |
| `pstack-kimi` | Kimi K3, `high` |
| `general`, `explore`, `comment-sicko` | The parent session's model. |

| Cursor default | opencode |
| --- | --- |
| `claude-opus-5-5-xhigh-fast` | `poteto-agent` |
| `claude-opus-5-5-high-fast` | `pstack-opus` |
| `claude-fable-5-2-high` panel seat | `pstack-gpt` |
| `gemini-4-neon-xhigh` panel seat | `pstack-kimi` |
| The Fable 5.2 escalation, after two Opus 5.5 runs of one brief fail | `pstack-gpt`. Same rule: only when the user names it or after two failed Opus runs. |
| `auto` or `inherit-parent` | `general`. |

A `pstack-*` seat runs only its brief, not poteto-mode, so a panel brief must carry everything the seat needs. Families for arena's vendor rules: Claude (Anthropic), GPT (OpenAI), Kimi (Moonshot). A budget change means editing the agents' `variant` in `opencode.jsonc`.

## Paths

| Cursor | opencode |
| --- | --- |
| `~/.cursor/skills/`, `.cursor/skills/` | `~/.agents/skills/`, `.agents/skills/`. opencode also reads `~/.claude/skills/`. |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `<pstack>`. There is one pinned copy and no version to compare. |
| `.cursor/rules/*.mdc`, always-applied rules | `AGENTS.md`. |
| The poteto-mode `SKILL.md` path a `poteto-agent` needs | `<pstack>/skills/poteto-mode/SKILL.md` |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | `<pstack>/<path>` when that file exists. Read the local copy. Give the user the URL when they need a link. |
| Transcripts in `~/.cursor/projects/<slug>/agent-transcripts/` | `opencode session list` and `opencode export <sessionID>`. |

## Cursor-only features

opencode has no Cursor Automations, Bugbot, cloud agents, or built-in PR tool. Use `gh` for PR work. When a step needs one of the others, put one line in your reply, `Skipped in opencode: <step>. <reason>.`, then go on. Bugbot comments already on a GitHub PR are ordinary review threads, so triage them like any other.
