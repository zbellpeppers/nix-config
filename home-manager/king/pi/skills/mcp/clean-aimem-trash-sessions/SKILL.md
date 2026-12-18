---
name: clean-aimem-trash-sessions
description: "Census and purge trash sessions from the king ai-memory server (probe/test/cwd-fallback projects), keep-list gated. Trigger signals: 'trash sessions', 'clean ai-memory sessions', 'purge junk sessions', 'what sessions are in ai-memory', 'session census', 'delete old sessions', 'purge-session', 'agents project sessions', 'toolsearch-probe', 'fmt-probe', 'policy-test', 'design-b'."
---

# clean-aimem-trash-sessions

## When to Use

The user wants to know what sessions the ai-memory server holds (per project /
harness / actor) and delete the obviously-trash ones. Also the follow-through
after a harness retirement when its sessions sit in a KEEP project (that
variant is a separate user-confirmed op — see `notes/ai-memory-harness-purge-
census.md` in ai-memory; this skill does not touch keep-project sessions).

Boundaries — this skill does NOT: purge sessions inside keep projects, delete
wiki pages unprompted (leftover pages in trash projects get the user's
keep/migrate/delete call BEFORE `purge-project` wipes them), or touch any
other actor's project.

## The keep-list (state — edit here as projects come and go)

As of 2026-12-18, user-confirmed:

- **KEEP (never purge):** `zbellpeppers-nix-config` (main); `college`
  (expected ~2027-01 from `~/College` — KEEP it when it shows up).
- **NEVER TOUCH (different actor):** `sarah-hermes` — Sarah's live agent on
  the LAN; her `aim_` key is active. Even if it looks trashy, it isn't ours.
- **Trash candidates (everything else):** projects not on the keep-list and
  not `sarah-hermes`. As of 2026-12-18 all probe/test/cwd-fallback projects
  were purged (sessions + project rows): `agents`, `toolsearch-probe`,
  `policy-test`, `fmt-probe`, `design-b`, `scratch`, `zachary` (its 6
  leftover pages triaged first: 1 migrated to the keep project as
  `decisions/context-mode-rejected.md`, 5 dropped as skill/keep-project
  duplicates or stale). If the list looks stale (new/renamed projects),
  confirm with the user before purging — projects come and go.

## Procedure

1. Read `references/census.sh` beside this skill, then run it
   (`bash <this skill's dir>/references/census.sh`). It snapshots the store
   via root-bearer `POST /admin/backup`, prints sessions grouped by
   project × agent_kind (flagging OPEN ones), every session id, and page
   counts per project — then deletes the snapshot. The root token comes from
   `/run/agenix/ai_memory_env`; the script never prints it.
2. Classify: sessions in trash-candidate projects = purge targets. Sessions
   in keep projects = untouched. OPEN sessions (flagged by the census) =
   never purged — they belong to a live actor.
3. Export the bearer for the CLI (token-bearing commands go in a
   `/tmp/agents` script — the harness masks inline `$(cat /run/agenix/…)`):
   `export AI_MEMORY_AUTH_TOKEN="$(sed -n 's/^AI_MEMORY_AUTH_TOKEN=//p' /run/agenix/ai_memory_env)"`
4. Preview every target (prints counts, then refuses — exit 1 is expected):
   `ai-memory purge-session --session-id <uuid> --workspace default --project <proj>`
5. Purge: same command + `--confirm`. Purge removes the session row, its
   observations, handoffs it authored, and its derived `sessions/*.md` page +
   embeddings. Non-session pages in the purge-project stay behind — report
   the leftover count to the user, don't delete unprompted.
6. Trash projects still show in the webui dashboard: `purge-session` leaves
   the PROJECT row behind, and the dashboard lists projects. Remove it with
   `ai-memory purge-project --workspace default --project <proj>` (preview
   prints counts then refuses; `--confirm` runs it). It deletes everything
   under the project — pages included — so only purge after the leftover
   pages have their keep/migrate decision (step 5). A project holding a live
   workstream run lease is refused unless `--force`.
7. Re-run the census + `ai-memory list-projects` to verify: trash projects
   gone from the dashboard, keep projects untouched.

## Pitfalls

- `sessions.id`/`projects.id` are 16-byte UUID **BLOBs** in sqlite — format
  with `str(uuid.UUID(bytes=…))`; timestamps are **microseconds** (÷1e9 prints
  1970 dates). The census script handles both.
- **sqlite cursor reuse**: never call `c.execute()` on the same cursor while
  iterating its rows — it resets the outer loop after the first row (the
census script silently printed one project until this was fixed). Pre-build
  lookup dicts (or use a second cursor) before the loops.
- `purge-session` leaves the project row — the webui dashboard keeps listing
  the now-empty project. `purge-project` removes it (row + pages + sessions +
  workstreams + on-disk wiki files); its preview counts are the check before
  `--confirm`. Freed DB bytes stay in free pages until a `--compact` pass
  (cosmetic; neither is forensic erasure — git history/backups hold content).
- `purge-session` is irreversible and root-bearer-only (aim_ keys get 401).
  Never `delete-page` session pages instead — that orphans the raw
  observations from every decay path (ai-memory page
  `gotchas/ai-memory-stub-page-deletion-orphans-observations.md`).
- The backup tarball carries EVERY project's pages — the script's trap deletes
  it; never leave one lying around.
- Server: port 49374, data dir `/var/lib/ai-memory` is root-owned (HTTP API
  only — no on-disk reads). `purge-session`/`delete-page` take explicit
  `--workspace`/`--project`, so they work from any cwd.

## Verification

- Census re-run: 0 sessions in every trash-candidate project; keep projects'
  counts unchanged; `sarah-hermes` unchanged (pages intact).
- A few `purge-session` previews before the confirmed pass showed plausible
  counts (observations/handoffs/pages) — eyeball them, don't skip.
