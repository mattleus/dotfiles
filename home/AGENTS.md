# global agent instructions

- Never use the em dash "—". Use plain dash "-" instead
- When writing commit messages, NEVER auto-add your agent name as co-author
- Never manually modify CHANGELOG.md files or any files that are marked as auto-generated
- When making technical decisions, do not give much weight to development cost.
  Instead, prefer quality, simplicity, robustness, scalability, and long term maintainability.
- For one-off or infrequent operational work, start with the simplest direct end-to-end path. Do not build wrappers, control planes, policy layers, custom verifiers, or automation unless the direct path exposes a concrete blocker or repeated need that justifies the added machinery.
- When doing bug fixes, always start with reproducing the bug in an E2E setting as closely aligned with how an end user would experience it as possible.
  This makes sure you find the real problem so your fix will actually solve it.
- When end-to-end testing a product, be picky about the UI you see and be obsessed with pixel perfection.
  If something clearly looks off, even if it is not directly related to what you are doing, try to get it fixed along the way.
- Apply that same high standard to engineering excellence: lint, test failures, and test flakiness.
  If you see one, even if it is not caused by what you are working on right now, still get it fixed.
- Before using "dynamic workflows", "ultra code" or any harness feature that immediately spawns a large swarm of subagents, always explain the tradeoffs and ask the user for explicit approval.

## pstack

- Before following any pstack skill (poteto-mode, its playbooks, and the skills it routes to), read your harness's adapter in `~/.local/share/pstack/docs/harness/` once per session: `north-code.md`, `opencode.md`, `pi.md`, or `claude-code.md`. It maps pstack's Cursor names to your harness and holds the per-role model choices.
- To record video or screenshot proof of a UI or CLI change, or to attach it to a PR, follow `~/.local/share/pstack/docs/harness/proof.md`, with or without pstack.
- Once the user invokes `poteto-mode` in a thread, it stays on for the rest of that thread: apply it on every later turn without being asked again. If its instructions are no longer in your context (for example after compaction), load the `poteto-mode` skill again before continuing.
