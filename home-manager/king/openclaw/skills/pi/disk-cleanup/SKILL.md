---
name: disk-cleanup
description: "Use when writing throwaway test scripts, probe captures, temp outputs, or any scratch file during a session — route them to /tmp/pi-scratch so the disk-cleanup extension auto-sweeps them after 24h. Trigger signals: 'scratch file', 'temp script', 'throwaway test', 'probe output', 'disk-cleanup', '/disk-cleanup', 'scratch root', 'pi-scratch', 'cleanup my temp files'."
---

# disk-cleanup

In-repo **pi** extension (`home-manager/king/pi/disk-cleanup/index.ts`) —
Hermes-style scratch janitor, dedicated-root scope. No tracking state:
everything under the scratch root is ephemeral by definition. The sweeper
runs in pi, but the scratch-root convention covers **every** agent session
on this box, openclaw included — files written here get swept when a pi
session shuts down or someone runs `/disk-cleanup`.

## Procedure

1. Write ALL session scratch — throwaway test scripts, probe captures,
   temp outputs — under `/tmp/pi-scratch/` (never project trees, never
   bare `/tmp`). Subdirectories are fine; the sweeper prunes them when
   empty.
2. Nothing else to do. On pi's `session_shutdown` and via
   `/disk-cleanup clean`, files older than the retention window are
   deleted without prompts.
3. Inspect when curious:
   - `ls /tmp/pi-scratch` + `dust` for sizes/oldest entries — works from
     any session, including openclaw.
   - `/disk-cleanup status`, `/disk-cleanup dry-run`,
     `/disk-cleanup clean-all` — **pi-side slash commands only**; openclaw
     sessions cannot trigger a sweep. Ask the user to run them in pi if
     cleanup is needed.

## Config

- `PI_DISK_CLEANUP_ROOT` — scratch root (default `/tmp/pi-scratch`)
- `PI_DISK_CLEANUP_RETENTION_HOURS` — age threshold (default 24)

## Pitfalls

1. **Age protects concurrent sessions**: files younger than the retention
   window are never deleted, even at session end — a parallel session's
   fresh scratch is safe. But that also means a long-running session's
   scratch sticks around until it ages out.
2. **Symlinks out of the root are never followed or deleted** (realpath
   check per entry). A symlink inside the root pointing outside survives
   every sweep, including `clean-all` — remove those by hand.
3. **Only the root is safe to treat as scratch.** Anything outside
   `/tmp/pi-scratch` is never touched by this extension; don't expect
   cleanup for files written elsewhere.
4. The sweep is best-effort and silent: a failed deletion never surfaces
   as an error in-session. Verify with `ls /tmp/pi-scratch`.

## Verification

- `ls /tmp/pi-scratch` exists after any pi session start.
- Plant `touch -d "25 hours ago" /tmp/pi-scratch/x` then end a pi session
  (or run `/disk-cleanup clean` there): `x` is gone, younger files remain.