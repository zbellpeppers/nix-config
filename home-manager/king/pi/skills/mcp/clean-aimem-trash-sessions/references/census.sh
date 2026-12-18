#!/usr/bin/env bash
# Census of the king ai-memory store: sessions per project x agent_kind
# (open/closed), every session id, pages per project. Read-only — the backup
# snapshot is deleted on exit. Root bearer from /run/agenix/ai_memory_env,
# never printed.
set -euo pipefail
WORK=$(mktemp -d /tmp/agents/aim-census.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
t=$(sed -n 's/^AI_MEMORY_AUTH_TOKEN=//p' /run/agenix/ai_memory_env)
curl -sf -X POST -H "Authorization: Bearer $t" -o "$WORK/backup.tar.gz" \
  "http://127.0.0.1:49374/admin/backup"
tar xzf "$WORK/backup.tar.gz" -C "$WORK"
DB=$(find "$WORK" -name memory.sqlite | head -1)
python3 - "$DB" <<'EOF'
import sqlite3, sys, uuid, datetime
db = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True)
c = db.cursor()
def sid(v): return str(uuid.UUID(bytes=v)) if isinstance(v, bytes) else str(v)
# Pre-build the project map: pj() must NOT c.execute() on the shared cursor
# mid-iteration — that resets the outer loop after its first row.
pjs = dict(c.execute("SELECT id, name FROM projects"))
def pj(pid):
    if pid is None: return "?"
    if pid in pjs: return pjs[pid]
    return (pid[:8].hex() if isinstance(pid, bytes) else str(pid)[:8])
def ts(v):
    return "-" if v is None else datetime.datetime.fromtimestamp(v/1e6, datetime.UTC).strftime("%Y-%m-%d %H:%M")
print("== sessions by project x agent_kind ==")
for proj, kind, n, open_n in c.execute("""
    SELECT project_id, agent_kind, COUNT(*),
           SUM(CASE WHEN ended_at IS NULL THEN 1 ELSE 0 END)
    FROM sessions GROUP BY 1,2 ORDER BY 1,2"""):
    print(f"{pj(proj)} | {kind} | {n} sessions | {open_n} OPEN")
print()
print("== session ids ==")
for s in c.execute("""SELECT project_id, agent_kind, id, ended_at, actor_user
                      FROM sessions ORDER BY project_id, agent_kind, started_at"""):
    print(f"{pj(s[0])} | {s[1]} | {sid(s[2])} | {'OPEN' if s[3] is None else ts(s[3])} | {s[4] or '-'}")
print()
print("== pages per project (latest only) ==")
for r in c.execute("SELECT project_id, COUNT(*) FROM pages WHERE is_latest=1 GROUP BY 1"):
    print(f"{pj(r[0])}: {r[1]} pages")
EOF
