---
name: review-memory
description: "Use when asked to run the daily memory review pass."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [mnemosyne, memory, review, maintenance]
    related_skills: [memory]
---

# Memory Review Pass

## When to Use

When the user asks for the memory review / consolidation pass
("run review-memory", "do the daily memory pass"). At most one pass per
day. The triage is mechanical by design — fixed query, fixed decision
rules — so one small, fast child subagent can do it; the parent session
only fetches the queue, spawns the child, and verifies the result.

## Procedure

### 1. Fetch the review queue (parent)

Read-only query of the mnemosyne DB. This is exactly the dashboard's
"Needs review" queue: active memories whose veracity is not `stated`.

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
    ORDER BY importance DESC
    LIMIT 40
""").fetchall()
print(json.dumps([
    {"id": r[0], "content": r[1], "veracity": r[2], "importance": r[3]}
    for r in rows
], indent=1))
EOF
```

- `LIMIT 40` keeps one pass small enough for a small model; the rest
  rolls over to tomorrow.
- 0 rows: report "queue empty" and skip straight to step 4.

### 2. Spawn ONE child for the triage (parent)

`delegate_task` with a single entry. The child sees nothing else, so the
brief must be self-contained. Include:

- the queue items from step 1, verbatim;
- the action table and hard rules below, verbatim;
- "You have the `mnemosyne_*` tools. Work through every item. Batch
  independent calls in one turn. Finish with a report: one line per
  item — id, action, one-line reason — plus a totals line
  (attested / fixed / dropped / kept)."

**Action table (goes in the brief):**

| Action | When | Tool call |
|---|---|---|
| attest | true as written, consistent with known facts | `mnemosyne_validate` action=attest, note = one-line reason |
| fix | right subject, wording inaccurate or stale | `mnemosyne_update` with minimally corrected content |
| drop | contradicts a known-stated fact, obsolete, or junk | `mnemosyne_validate` action=invalidate (note names the contradicting fact); `mnemosyne_forget` only for pure junk or duplicates |
| keep | can't verify from available context | no call — list it in the report |

**Hard rules (go in the brief):**

- When in doubt, keep. A keep means "unverified", not "wrong".
- drop requires naming the contradicting fact in the note.
- Similar is not contradictory: two near-duplicate memories can both be
  true (different facets). Never drop on similarity alone.
- Never touch canonical slots (`mnemosyne_*_canonical`) or persona facts
  — if one appears in the queue, list it in the report for the main agent.
- Do not create new memories during the pass.

Which model the child runs on is the operator's choice (model routing);
this skill only mandates that there is exactly one child.

### 3. Verify (parent)

The child's report is a self-report, not truth. Check:

1. Re-run the step-1 count query (same SQL, `COUNT(*)`, no LIMIT): the
   count must have dropped by exactly the number of items the child
   reported as dropped.
2. Spot-check 2–3 dropped ids with `mnemosyne_get` (valid_until set, or
   row gone) and 2–3 attested ids (validator + validated_at set).
3. Any mismatch: do not re-delegate — fix that one item yourself and say
   so in the report.

### 4. Consolidate (parent)

Call `mnemosyne_sleep` once — the consolidation half of the pass:
compresses stale working memories into episodic summaries.

### 5. Report to the user

- queue size before → after;
- counts per action;
- every fixed/dropped item: id, first ~60 chars, action, one-line reason;
- any canonical/persona items the child flagged.

## Pitfalls

- `sqlite3` CLI is not on PATH — use `python3` + the sqlite3 module as
  shown in step 1.
- The dashboard server (127.0.0.1:8765) may be down: it is a gateway
  coprocess and dies on gateway restart. The DB query does not depend on
  it — do not start the dashboard for this pass.
- Attesting does NOT clear the dashboard badge: the queue filters on the
  `veracity` column, and attest only writes validator/validated_at. The
  badge shrinks only via invalidate/delete. Say so in the report so the
  user is not surprised.
- A `fix` (mnemosyne_update) also leaves the item in the queue — the
  veracity tag is unchanged. Only drops reduce the count.
