import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { execFile } from "node:child_process";
import { readFileSync, readdirSync, statSync } from "node:fs";
import { dirname, join } from "node:path";

// On a new session start, close this project's stale ai-memory sessions so
// cut-off sessions (crashed terminals, quota-killed runs) don't linger as
// "open" and trigger recovery snapshots in every new session:
//   - the newest non-current session is finalized unconditionally (the one
//     just left behind; a no-op when it ended cleanly),
//   - older sessions only past STALE_AFTER_MS of transcript silence.
// Own (+ unattributed) sessions only — never --all-owners. Best-effort:
// failures are silent and never disturb the session.

const STALE_AFTER_MS = 60 * 60 * 1000;
const AI_MEMORY_BIN = "/run/current-system/sw/bin/ai-memory";

function sessionIdOf(file: string): string | undefined {
  try {
    const header = JSON.parse(readFileSync(file, "utf8").split("\n", 1)[0]);
    return header?.type === "session" && typeof header.id === "string"
      ? header.id
      : undefined;
  } catch {
    return undefined;
  }
}

function finalize(sessionId: string, cwd: string): void {
  execFile(
    AI_MEMORY_BIN,
    ["finalize-session", "--agent", "pi", "--session-id", sessionId],
    { cwd, timeout: 120_000 },
    () => {},
  );
}

export default function (pi: ExtensionAPI): void {
  pi.on("session_start", async (event: any, ctx: any) => {
    try {
      if (event?.reason !== "new" && event?.reason !== "startup") return;
      const currentFile: string | undefined =
        ctx.sessionManager.getSessionFile();
      if (!currentFile) return;
      const dir = dirname(currentFile);
      const cwd: string = ctx.sessionManager.getCwd();
      const currentId = sessionIdOf(currentFile);
      const entries = readdirSync(dir)
        .filter((f) => f.endsWith(".jsonl"))
        .map((f) => join(dir, f))
        .filter((f) => f !== currentFile)
        .map((f) => ({
          file: f,
          id: sessionIdOf(f),
          mtime: statSync(f).mtimeMs,
        }))
        .filter((e) => e.id !== undefined && e.id !== currentId);
      entries.sort((a, b) => b.mtime - a.mtime);
      const now = Date.now();
      entries.forEach((e, i) => {
        if (i === 0 || now - e.mtime > STALE_AFTER_MS) finalize(e.id!, cwd);
      });
    } catch {
      // the reaper must never disturb the session
    }
  });
}
