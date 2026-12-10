import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { execFile } from "node:child_process";
import { readFileSync, readdirSync, statSync } from "node:fs";
import { dirname, join } from "node:path";

// On a new session start, close this project's stale ai-memory sessions so
// cut-off sessions (crashed terminals, quota-killed runs) don't linger as
// "open" and trigger recovery snapshots in every new session:
//   - the newest non-current session is finalized once its transcript has
//     been quiet for LEAVE_BEHIND_QUIET_MS (a still-running pi-web tab
//     writes continuously; finalizing it unconditionally would close a
//     live session when another tab opens a new one),
//   - older sessions only past STALE_AFTER_MS of transcript silence.
// finalize-session is an admin endpoint: it needs the root token from
// /run/agenix/ai_memory_env (the aim_ user key gets 403), and the owner
// filter needs --all-owners because pi-web sessions can be captured under
// a different actor id than the reaper's own. Best-effort: failures are
// silent and never disturb the session.

const STALE_AFTER_MS = 60 * 60 * 1000;
const LEAVE_BEHIND_QUIET_MS = 10 * 60 * 1000;
const AI_MEMORY_BIN = "/run/current-system/sw/bin/ai-memory";
const AI_MEMORY_ROOT_ENV = "/run/agenix/ai_memory_env";

function rootToken(): string | undefined {
  try {
    const m = readFileSync(AI_MEMORY_ROOT_ENV, "utf8").match(
      /^AI_MEMORY_AUTH_TOKEN=(.*)$/m,
    );
    return m?.[1]?.trim() || undefined;
  } catch {
    return undefined;
  }
}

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
  const token = rootToken();
  if (!token) return;
  execFile(
    AI_MEMORY_BIN,
    [
      "finalize-session",
      "--agent",
      "pi",
      "--session-id",
      sessionId,
      "--all-owners",
    ],
    {
      cwd,
      timeout: 120_000,
      env: { ...process.env, AI_MEMORY_AUTH_TOKEN: token },
    },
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
        const quietMs = now - e.mtime;
        if (i === 0 ? quietMs > LEAVE_BEHIND_QUIET_MS : quietMs > STALE_AFTER_MS) {
          finalize(e.id!, cwd);
        }
      });
    } catch {
      // the reaper must never disturb the session
    }
  });
}
