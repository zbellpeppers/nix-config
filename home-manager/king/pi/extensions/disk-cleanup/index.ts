import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { existsSync, mkdirSync, readdirSync, realpathSync, statSync, unlinkSync, rmdirSync } from "node:fs";
import { join } from "node:path";

// disk-cleanup: ephemeral scratch janitor, scratch-root-only scope.
//
// All agent scratch (throwaway test scripts, probe outputs, temp captures)
// belongs under a single dedicated root (default /tmp/pi-scratch). Everything
// under that root is ephemeral by definition, so cleanup needs no tracking
// state: anything older than the retention window is deleted, unconditionally
// and without prompts. Concurrent sessions are protected by age — files newer
// than the window are never touched.
//
// Safety rules:
//   - ONLY paths that resolve (realpath) under the root are ever deleted.
//     Symlinks pointing outside the root are skipped, never followed.
//   - The root itself is never removed; empty subdirectories are pruned
//     bottom-up after file deletion.
//   - Every operation is best-effort: failures are silent, the session is
//     never disturbed.
//
// Config (env):
//   PI_DISK_CLEANUP_ROOT             scratch root (default /tmp/pi-scratch)
//   PI_DISK_CLEANUP_RETENTION_HOURS  age threshold (default 24)

const DEFAULT_ROOT = "/tmp/pi-scratch";
const DEFAULT_RETENTION_HOURS = 24;

function scratchRoot(): string {
  return process.env.PI_DISK_CLEANUP_ROOT || DEFAULT_ROOT;
}

function retentionMs(): number {
  // Empty/whitespace env means unset — Number("") is 0, which would mean
  // "delete everything". "0" (clean-all's swap) stays a valid zero.
  const raw = process.env.PI_DISK_CLEANUP_RETENTION_HOURS?.trim();
  if (!raw) return DEFAULT_RETENTION_HOURS * 60 * 60 * 1000;
  const hours = Number(raw);
  return Number.isFinite(hours) && hours >= 0 ? hours * 60 * 60 * 1000 : DEFAULT_RETENTION_HOURS * 60 * 60 * 1000;
}

interface SweepResult {
  filesDeleted: number;
  bytesFreed: number;
  dirsPruned: number;
  skippedOutside: number;
  errors: number;
}

function ensureRoot(): string | null {
  try {
    const root = scratchRoot();
    if (!existsSync(root)) mkdirSync(root, { recursive: true });
    // Operate on the real path so symlinked roots behave predictably.
    return realpathSync(root);
  } catch {
    return null;
  }
}

function isInside(root: string, candidate: string): boolean {
  return candidate === root || candidate.startsWith(root + "/");
}

// Walk the root; delete files older than the retention window; prune empty
// dirs bottom-up. `dryRun` lists instead of deleting.
function sweep(root: string, dryRun: boolean): SweepResult {
  const res: SweepResult = {
    filesDeleted: 0,
    bytesFreed: 0,
    dirsPruned: 0,
    skippedOutside: 0,
    errors: 0,
  };
  const cutoff = Date.now() - retentionMs();
  const emptyDirs: string[] = [];

  const walk = (dir: string): void => {
    let entries;
    try {
      entries = readdirSync(dir, { withFileTypes: true });
    } catch {
      res.errors++;
      return;
    }
    let stillHasChildren = false;
    for (const entry of entries) {
      const full = join(dir, entry.name);
      try {
        if (entry.isDirectory()) {
          // Never follow a symlink out of the root.
          const real = realpathSync(full);
          if (!isInside(root, real)) {
            res.skippedOutside++;
            continue;
          }
          walk(real);
          // A directory counts as prunable only if it is now empty.
          try {
            if (readdirSync(real).length === 0) emptyDirs.push(real);
            else stillHasChildren = true;
          } catch {
            res.errors++;
          }
        } else {
          const st = statSync(full); // follows symlinks; check target below
          const real = realpathSync(full);
          if (!isInside(root, real)) {
            res.skippedOutside++;
            continue;
          }
          if (st.mtimeMs < cutoff) {
            if (!dryRun) unlinkSync(full);
            res.filesDeleted++;
            res.bytesFreed += st.size;
          } else {
            stillHasChildren = true;
          }
        }
      } catch {
        res.errors++;
      }
    }
    if (!stillHasChildren && dir !== root) emptyDirs.push(dir);
  };

  walk(root);

  // Prune empty dirs bottom-up (deepest first), never the root itself.
  const byDepthDesc = emptyDirs.sort((a, b) => b.split("/").length - a.split("/").length);
  for (const dir of byDepthDesc) {
    if (dir === root) continue;
    try {
      if (!dryRun) rmdirSync(dir); // fails loudly if non-empty — fine
      res.dirsPruned++;
    } catch {
      /* non-empty or gone; ignore */
    }
  }
  return res;
}

function scan(root: string): { files: number; dirs: number; bytes: number; oldestMs: number | null; largest: Array<{ path: string; size: number }> } {
  const out = { files: 0, dirs: 0, bytes: 0, oldestMs: null as number | null, largest: [] as Array<{ path: string; size: number }> };
  const walk = (dir: string): void => {
    let entries;
    try {
      entries = readdirSync(dir, { withFileTypes: true });
    } catch {
      return;
    }
    for (const entry of entries) {
      const full = join(dir, entry.name);
      try {
        if (entry.isDirectory()) {
          out.dirs++;
          walk(full);
        } else {
          const st = statSync(full);
          out.files++;
          out.bytes += st.size;
          if (out.oldestMs === null || st.mtimeMs < out.oldestMs) out.oldestMs = st.mtimeMs;
          out.largest.push({ path: full, size: st.size });
        }
      } catch {
        /* skip unreadable */
      }
    }
  };
  walk(root);
  out.largest.sort((a, b) => b.size - a.size);
  out.largest = out.largest.slice(0, 5);
  return out;
}

function fmtBytes(n: number): string {
  if (n < 1024) return `${n}B`;
  if (n < 1024 * 1024) return `${(n / 1024).toFixed(1)}KiB`;
  return `${(n / 1024 / 1024).toFixed(1)}MiB`;
}

export default function (pi: ExtensionAPI) {
  pi.on("session_start", async () => {
    ensureRoot();
  });

  // Quiet age-based sweep on teardown. Concurrent sessions are protected by
  // the retention window; nothing younger than it is ever touched.
  pi.on("session_shutdown", async () => {
    try {
      const root = ensureRoot();
      if (!root) return;
      sweep(root, false);
    } catch {
      /* best-effort */
    }
  });

  pi.registerCommand("disk-cleanup", {
    description:
      "Manage the pi scratch root (/tmp/pi-scratch): status | dry-run | clean | clean-all",
    handler: async (args, ctx) => {
      const sub = (args || "status").trim().split(/\s+/)[0];
      const root = ensureRoot();
      if (!root) {
        ctx.ui.notify(`disk-cleanup: cannot create/access ${scratchRoot()}`, "error");
        return;
      }
      const retentionH = retentionMs() / 3600000;

      if (sub === "status") {
        const s = scan(root);
        const oldest = s.oldestMs
          ? new Date(s.oldestMs).toISOString().replace("T", " ").slice(0, 16)
          : "—";
        const lines = [
          `scratch root: ${root}`,
          `retention: ${retentionH}h`,
          `${s.files} files, ${s.dirs} dirs, ${fmtBytes(s.bytes)}`,
          `oldest: ${oldest}`,
        ];
        if (s.largest.length) {
          lines.push("largest:");
          for (const l of s.largest) lines.push(`  ${fmtBytes(l.size).padStart(9)}  ${l.path}`);
        }
        ctx.ui.notify(lines.join("\n"), "info");
        return;
      }

      if (sub === "dry-run") {
        const r = sweep(root, true);
        ctx.ui.notify(
          `dry-run: would delete ${r.filesDeleted} files (${fmtBytes(r.bytesFreed)}), prune ${r.dirsPruned} empty dirs, skip ${r.skippedOutside} outside-root`,
          "info",
        );
        return;
      }

      if (sub === "clean") {
        const r = sweep(root, false);
        ctx.ui.notify(
          `cleaned: ${r.filesDeleted} files (${fmtBytes(r.bytesFreed)}), pruned ${r.dirsPruned} dirs${r.skippedOutside ? `, skipped ${r.skippedOutside} outside-root` : ""}`,
          "info",
        );
        return;
      }

      if (sub === "clean-all") {
        const ok = await ctx.ui.confirm(
          "disk-cleanup: clean-all",
          `Delete EVERYTHING under ${root} (all sessions' scratch, regardless of age)?`,
        );
        if (!ok) return;
        const r = sweep(root, false);
        // Second pass with a zero cutoff to catch young files too.
        const prev = process.env.PI_DISK_CLEANUP_RETENTION_HOURS;
        process.env.PI_DISK_CLEANUP_RETENTION_HOURS = "0";
        try {
          sweep(root, false);
        } finally {
          if (prev === undefined) delete process.env.PI_DISK_CLEANUP_RETENTION_HOURS;
          else process.env.PI_DISK_CLEANUP_RETENTION_HOURS = prev;
        }
        ctx.ui.notify(`clean-all: ${r.filesDeleted}+ files removed from ${root}`, "info");
        return;
      }

      ctx.ui.notify(
        `disk-cleanup usage: /disk-cleanup [status|dry-run|clean|clean-all] (root: ${root}, retention: ${retentionH}h)`,
        "info",
      );
    },
  });
}