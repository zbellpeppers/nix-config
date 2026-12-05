---
name: review-memory
description: "Use when asked to run the daily memory review pass."
author: "Zachary Bell Peppers"
version: "3"
metadata:
  hermes:
    tags: [mnemosyne, memory, review, maintenance]
    related_skills: [memory]
---

# Memory Review Pass

## When to Use

When the user asks for the memory review / consolidation pass
("run review-memory", "do the daily memory pass"). At most one pass per
day.

**How to run this skill:** do steps 1 to 6 in order, nothing else.
Every step below is a fixed thing to copy: a command, a template to
fill in, or a tool call. Do not improvise between steps. If a step
fails in a way this skill does not describe, STOP and tell the user
which step failed and paste the error. Do not try to fix it yourself.

Two roles:

- **You** make every tool call: the queries, the delegate_task call,
  the mnemosyne calls, the sleep.
- **One child subagent** judges the items and writes verdicts. The
  child has NO tools at all — never ask it to call anything. It only
  reads text and replies with text.

## Steps

### Step 1 — fetch the queue

Run this command exactly (copy the whole block):

```
python3 - <<'EOF'
import sqlite3, json
con = sqlite3.connect(
    "file:/home/zachary/.hermes/mnemosyne/data/mnemosyne.db?mode=ro",
    uri=True)
rows = con.execute("""
    SELECT id, content, veracity, importance
    FROM working_memory
    WHERE COALESCE(superseded_by, '') = ''
      AND veracity IN ('inferred', 'tool', 'imported', 'unknown')
      AND (valid_until IS NULL OR valid_until > datetime('now'))
    ORDER BY importance DESC
    LIMIT 20
""").fetchall()
print(json.dumps([
    {"id": r[0], "content": r[1], "veracity": r[2], "importance": r[3]}
    for r in rows
], indent=1))
EOF
```

- It prints a JSON array. Remember it — step 2 needs it.
- If it prints `[]`: tell the user "queue empty, nothing to review"
  and go straight to step 6.
- If the command errors: stop and show the user the error.

### Step 2 — spawn ONE judging child

Call `delegate_task` with exactly one task. Set its `goal` to the
template below, with `<QUEUE ITEMS>` replaced by the JSON array from
step 1 (paste it in place of the placeholder, nothing else changes):

```
You are judging memories stored for Zachary, a NixOS power user
(host "king", nix-config flake repo, xonsh shell, Zed editor,
hermes agent setup). You have no tools and must not try to use any —
just read the items and reply with your verdicts.

The question for each item: "Is this a durable memory worth keeping —
a stable fact, preference, decision, or insight about the owner — and
is it accurate?" Pick exactly one action:
- attest: it IS a durable memory and it is accurate as written — you
  are confirming it.
- drop: it is NOT a durable memory — a one-off request, a transient
  status ("rebuild done", "one moment"), conversation filler, or a raw
  "[USER] ..." chat fragment stating no stable fact (put "ephemeral
  chat message" in reason); OR it is false, obsolete, or contradicted
  (then name the contradicting fact in reason).
- fix: durable and mostly right, but the wording is inaccurate or
  stale. Also provide "fix_content" with the corrected wording (minimal
  change, keep every fact that is right).
- keep: you cannot tell from the information given.

Rules:
- Most raw "[USER] ..." chat messages are ephemeral: drop them. You
  do not need certainty to drop noise — only to drop a real fact.
- When in doubt about a real fact, choose keep. A keep means
  "unverified", not "wrong".
- Similar items are not contradictions: two near-identical memories
  can both be true. Never drop on similarity alone.
- Never drop an item that records a user preference, even if it is a
  chat message.
- Items about a state that changes over time (versions, processes,
  "current" facts) that you cannot verify: keep, not drop.

Reply with ONLY a JSON array — one object per item, same order:
{"id": "...", "action": "attest|fix|drop|keep",
 "reason": "one short sentence",
 "fix_content": "corrected wording, only when action is fix"}

Items:
<QUEUE ITEMS>
```

The child's final answer is that JSON array. The child runs on the same
model as you (this box loads one model — there is no per-child model
choice); you just make the one delegate_task call.

### Step 3 — read the child's verdicts

The child's reply should be a JSON array. To get it:

1. If it is inside a code fence (``` ... ```), remove the fence.
2. If there is text before or after the array, ignore that text.
3. What remains must be a JSON array of objects with `id` and
   `action`. That is your verdict list.

If you cannot get a usable array at all: judge the items yourself, one
by one, using the exact rules in the step-2 template, and note in the
final report that you judged them yourself.

### Step 4 — apply the verdicts

For each verdict in the list, make this one tool call (skip `keep`
verdicts — they get no call):

- `attest` → call `mnemosyne_validate` with
  `action: "attest"`, `memory_id: <id>`, `note: <reason>`.
- `fix` → call `mnemosyne_validate` with `action: "update"`,
  `memory_id: <id>`, `new_content: <fix_content>`, `note: <reason>`.
  (Not `mnemosyne_update` — it returns not_found for legacy-migrated ids;
  `mnemosyne_validate` resolves them.)
- `drop` → call `mnemosyne_validate` with
  `action: "invalidate"`, `memory_id: <id>`, `note: <reason>`.
  (Use `mnemosyne_forget` with `memory_id: <id>` instead ONLY when the
  item is an exact duplicate of another item you are keeping.)

Do all the calls; do not stop early. If one call errors, note it and
continue with the rest.

### Step 5 — verify

Run this command exactly (copy the whole block):

```
python3 - <<'EOF'
import sqlite3
con = sqlite3.connect(
    "file:/home/zachary/.hermes/mnemosyne/data/mnemosyne.db?mode=ro",
    uri=True)
n = con.execute("""
    SELECT COUNT(*) FROM working_memory
    WHERE COALESCE(superseded_by, '') = ''
      AND veracity IN ('inferred', 'tool', 'imported', 'unknown')
      AND (valid_until IS NULL OR valid_until > datetime('now'))
""").fetchone()[0]
print(n)
EOF
```

Then call `mnemosyne_get` with `memory_id: <id>` for 2 or 3 of the
dropped ids. A drop worked when the returned memory has `valid_until`
set (or the id is not found).

If anything looks wrong: fix that one item yourself with the step-4
calls, and say so in the report. Do not spawn another child.

### Step 6 — consolidate and report

1. Call `mnemosyne_sleep` once, with no arguments.
2. Tell the user, filling in the real numbers:

```
Memory review pass done.
Queue: <count before step 4> -> <number from step 5>
Verdicts: <N> attest, <N> fix, <N> drop, <N> keep.
Dropped: <for each: id, first 60 chars, one-line reason>
Fixed:   <for each: id, one-line what changed>
<Only if you judged items yourself: "I judged N items myself because
the child's reply was unusable.">
Note: attested items stay on the dashboard's "needs review" badge —
only drops shrink it.
```

## Pitfalls

- The child has no `mnemosyne_*` tools. If you find yourself writing a
  mnemosyne tool name into the child's goal, stop — that is the bug
  from last time. All mnemosyne calls are yours, in steps 4 and 5.
- `sqlite3` CLI is not on PATH. The `python3 - <<'EOF'` blocks are the
  only way to query the DB.
- Do not start the dashboard server (127.0.0.1:8765) for this pass. It
  is often down (it dies when the hermes gateway restarts) and the DB
  query does not need it.
