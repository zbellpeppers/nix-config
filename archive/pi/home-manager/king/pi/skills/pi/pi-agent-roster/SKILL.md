---
name: pi-agent-roster
description: "Local roster of pi-subagents builtin agents on this machine. Trigger signals: 'Unknown agent: default', which subagent name to use, what agents are available, picking agent for a subagent call."
---

# pi-agent-roster

Which `subagent` agent names exist on THIS box. For the tool itself (call
shapes, workflows, briefs, orchestration rules) use the `pi-subagents`
skill bundled with the extension.

## When to Use

Any time a task says to spawn/launch a subagent, or the `subagent` tool
errors with an unknown agent name. Not for the `delegate_task` orchestration
array in AGENTS.md (that is a different mechanism).

## Procedure

1. Pick a **named** agent from the builtin set (lives at
   `~/.pi/agent/npm/node_modules/pi-subagents/agents/`):
   - `delegate` — lightweight, inherits the parent model; the generic
     all-purpose choice (reviews, follow-ups, "just run this task").
   - `reviewer` — code diffs, plans, PR/issue validation.
   - `worker` — implementation of normal tasks.
   - `researcher` — web research briefs.
   - `oracle` — decision-consistency / drift protection.
   - `scout` — fast codebase recon for handoff context.
   - `claude-code`, `codex-exec`, `cursor-agent` (+ `-writer` variants) —
     external CLI integrations, need their own auth; avoid unless asked.
2. Call `subagent({ agent: "<name>", label: "...", task: "..." })`.
3. It returns detached with a run id — do **not** sleep/poll; native
   completion wakes you. One-shot check: `subagent({ action: "status", id: "..." })`.
   Fan-out is capped (64 concurrent per session).

## Pitfalls

- There is **no `default` agent** — `agent: "default"` fails with
  `Unknown agent: default` and the error lists the available names.
  Use `delegate` for the generic case.
- User-defined agent dirs (`~/.pi/agent/agents/`, `~/.agents/`) are absent/
  empty on this box — only the npm builtins exist. New builtins appear after
  a pi-subagents package update, which is a `packages` change in
  `home-manager/king/pi/default.nix` (see pi-config skill).

## Verification

A successful call returns `Async: <agent> [<id>]` and `Detached`.
The error path returns the consulted agent-definition directories plus the
full available-agent list — read that list rather than guessing.
