# pstack in North Code

pstack skills use Cursor names. In North Code, read this file once per thread, then map each Cursor name in a skill with the tables below. `<pstack>` is `~/.local/share/pstack`, the folder that holds `skills/` and `docs/`. If a Cursor field has no row, drop it and say so. Never pass a field or value the tool schema rejects.

This file is managed by `pstack.nix` in the dotfiles repo. Edit it there, not here.

## Tools

| Cursor | North Code |
| --- | --- |
| `Task` | The `subagent` tool. |
| `AskQuestion` | The `question` tool. |
| Open a todolist, or copy steps into the todolist tool | Use the thread's todo tool if it has one. Otherwise keep the list in your reply and update it at each phase. |
| Run another pstack skill (`/name` or "the **name** skill") | The `skill` tool with that name. If it refuses, `read` `<pstack>/skills/<name>/SKILL.md` and follow it. When you tell the user to type it, write `$<name>`. |
| `Await` | Subagents report back when they go idle. Do not poll. For a background shell, use `t3_background_wait`. |

## Subagent fields

| Cursor | North Code |
| --- | --- |
| `subagent_type: generalPurpose` | `agent: "general"` |
| `subagent_type: "poteto-agent"`, `"comment-sicko"` | `agent: "poteto-agent"`, `agent: "comment-sicko"` |
| `readonly: true` | `agent: "explore"`. Also say "do not edit files" in the brief and check `git status` afterward. |
| `readonly: false` | `agent: "general"` or `"poteto-agent"`. |
| `environment: "cloud"` | `delegate_task` with `isolation: "worktree"`. Name the branch or commit the worker starts from. |
| `environment: "local"` | Omit. |
| `cloud_base_branch: <b>` | Tell the worker to check out `<b>` first. |
| `run_in_background: true` | Omit. Subagents always run in the background. |
| `resume` | Pass the earlier child's `sessionID`, only in the cases poteto-mode's Subagents section allows. Otherwise spawn a fresh one with the earlier report in its brief. |
| `file_attachments` | List the paths in the brief. |
| `model` | Pass `model` on every spawn as `providerID/modelID#variant`, taken from the Models section. |

## Models

These lines replace `~/.cursor/rules/pstack-models.mdc`. Treat them as that rule: each skill reads its role's line from here. Values are `providerID/modelID#variant`. The variant is the effort, so a budget step changes only the part after `#`. `-fast` has no equivalent; drop it.

```
# defaults: 3
# budget: large (xhigh)
feature, refactoring: control-plane/claude-opus-5-5#xhigh
bug-fix: control-plane/claude-opus-5-5#xhigh
perf-issue: control-plane/claude-opus-5-5#xhigh
hillclimb: control-plane/claude-opus-5-5#xhigh
judgment and prose: control-plane/claude-opus-5-5#xhigh
arena runners: control-plane/claude-opus-5-5#high, control-plane/gpt-6.2-sol#high, control-plane/oss/kimi-k3-b200-pd-1p1d#high
arena cross-judge pool: control-plane/gpt-6.2-sol#high, control-plane/oss/kimi-k3-b200-pd-1p1d#high
swarm workers: control-plane/claude-opus-5-5#high
interrogate reviewers: control-plane/claude-opus-5-5#high, control-plane/gpt-6.2-sol#high, control-plane/oss/kimi-k3-b200-pd-1p1d#high
```

| Cursor default | North Code |
| --- | --- |
| `claude-opus-5-5-xhigh-fast` | `control-plane/claude-opus-5-5#xhigh` |
| `claude-opus-5-5-high-fast` | `control-plane/claude-opus-5-5#high` |
| `claude-fable-5-2-high` panel seat | `control-plane/gpt-6.2-sol#high` |
| `gemini-4-neon-xhigh` panel seat | `control-plane/oss/kimi-k3-b200-pd-1p1d#high`. Kimi K3 has no `xhigh`. |
| The Fable 5.2 escalation, after two Opus 5.5 runs of one brief fail | `control-plane/gpt-6.2-sol#xhigh`. Same rule: only when the user names it or after two failed Opus runs. |
| `auto` or `inherit-parent` | Omit `model`. |

Families for arena's vendor rules: Claude (Anthropic), GPT (OpenAI), Kimi (Moonshot). If the tool rejects a value, drop to the role's other entries, then omit `model`, and say so.

## Paths

| Cursor | North Code |
| --- | --- |
| `~/.cursor/skills/`, `.cursor/skills/` | `~/.agents/skills/`, `.agents/skills/`. North Code also reads `~/.claude/skills/`. |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `<pstack>`. There is one pinned copy and no version to compare. |
| `.cursor/rules/*.mdc`, always-applied rules | `AGENTS.md`. |
| The poteto-mode `SKILL.md` path a `poteto-agent` needs | `<pstack>/skills/poteto-mode/SKILL.md` |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | `<pstack>/<path>` when that file exists. Read the local copy. Give the user the URL when they need a link. |
| Transcripts in `~/.cursor/projects/<slug>/agent-transcripts/` | North Code threads. Read them with `t3_thread_read`, and find them with the thread listing tools. |

## North Code features that replace Cursor ones

| Cursor | North Code |
| --- | --- |
| Built-in PR tool | The `pull_request_*` tools, plus `ci_logs` and `ci_rerun`. Link every PR you open. |
| Built-in babysit, or `/loop` on a PR | The Babysit playbook drives the work. For waiting on checks and reviews, use `watch_pull_request`, not sleeps or polling. |
| Cursor cloud agents | `delegate_task` with `isolation: "worktree"`. |
| `SendToUser` secret requests | `request_secret`. |

## Cursor-only features

North Code has no Cursor Automations or Bugbot. When a step needs one, put one line in your reply, `Skipped in North Code: <step>. <reason>.`, then go on. Bugbot comments already on a GitHub PR are ordinary review threads, so triage them like any other.
