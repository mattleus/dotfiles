# pstack in pi

pstack skills use Cursor names. In pi, read this file once per session, then map each Cursor name in a skill with the tables below. `<pstack>` is `~/.local/share/pstack`, the folder that holds `skills/` and `docs/`. If a Cursor field has no row, drop it and say so.

This file is managed by `pstack.nix` in the dotfiles repo. Edit it there, not here.

## No subagents

pi has no subagent tool. Every `Task` spawn, `poteto-agent` delegate, `swarm` worker, `arena` runner and `interrogate` reviewer becomes work you do yourself in this session, one brief at a time, in the order the step gives. Keep each one's output short in your context, per the guard-the-context-window principle. A step whose point is a different vendor's view, such as an arena panel, a cross-judge or an interrogate panel, can't run here: put one line in your reply, `Skipped in pi: <step>. No subagents, so no second model.`, do your own pass in its place, and say that your pass is one model's view.

## Tools

| Cursor | pi |
| --- | --- |
| `AskQuestion` | Ask in plain text. |
| Open a todolist, or copy steps into the todolist tool | Keep the list in your reply and update it at each phase. |
| Run another pstack skill (`/name` or "the **name** skill") | `read` `<pstack>/skills/<name>/SKILL.md` and follow it. When you tell the user to type it, write `/skill:<name>`. |
| `Grep`, `Glob` | `bash` with `rg` and `fd` or `find`. |
| `environment: "cloud"` | Work in a `git worktree add` checkout and name it in your reply. |

## Models

There are no spawns, so pstack's per-role models don't apply. The session's model does everything. When the user wants a second opinion, tell them to start another pi session on another vendor, such as `pi --model cohere-acp/gpt-6.2-sol:high`, and paste its result back.

## Paths

| Cursor | pi |
| --- | --- |
| `~/.cursor/skills/`, `.cursor/skills/` | `~/.agents/skills/`, `.agents/skills/`. pi also reads `~/.pi/agent/skills/`. |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `<pstack>`. There is one pinned copy and no version to compare. |
| `.cursor/rules/*.mdc`, always-applied rules | `AGENTS.md`. |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | `<pstack>/<path>` when that file exists. Read the local copy. Give the user the URL when they need a link. |
| Transcripts in `~/.cursor/projects/<slug>/agent-transcripts/` | `~/.pi/agent/sessions/`. |

## Cursor-only features

pi has no Cursor Automations, Bugbot, cloud agents, or built-in PR tool. Use `gh` for PR work. When a step needs one of the others, put one line in your reply, `Skipped in pi: <step>. <reason>.`, then go on.
