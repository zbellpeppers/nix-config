import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { execFile } from "node:child_process";

// Git commit nudge: when the agent settles after apparently completing a
// task (completion phrasing in one of the most recent assistant messages —
// tool-call-only messages are skipped, a turn can end on a tool call)
// AND the session's cwd has
// uncommitted changes, inject one continuation asking the agent to produce
// a one-line commit message via the generate-git-commit skill. The agent
// only PROPOSES the message — committing/staging/pushing stays human work.
//
// Anti-spam: per session (keyed by session file) we remember the hash of
// the porcelain output we last nudged for; the same changeset never
// re-nudges, a new changeset does.

import { createHash } from "node:crypto";

const COMPLETION =
  /\b(done|complete[d]?|finished|wrapped up|landed|activated|shipped|all (?:tests?|checks?|builds?|verifications?) (?:pass|passed))\b/i;

const MAX_TRACKED_SESSIONS = 100;

function gitStatus(cwd: string): Promise<string | null> {
  return new Promise((resolve) => {
    execFile(
      "git",
      ["-C", cwd, "status", "--porcelain"],
      { timeout: 5000, maxBuffer: 1024 * 1024 },
      (err, stdout) => resolve(err ? null : stdout),
    );
  });
}

function textOf(content: unknown): string {
  if (typeof content === "string") return content;
  if (Array.isArray(content))
    return content
      .map((b) => (b && typeof b === "object" && "text" in b ? String((b as { text: unknown }).text) : ""))
      .join(" ");
  return "";
}

export default function (pi: ExtensionAPI) {
  const lastNudged = new Map<string, string>(); // session file -> porcelain hash

  pi.on("agent_before_settle", async (event, ctx) => {
    try {
      if (typeof ctx.isSubagentInfo === "function" && ctx.isSubagentInfo()) return;

      // 1. A recent assistant message must signal task completion.
      //    Skip tool-call-only messages: a turn often ends on a tool call
      //    with no text, and the completion phrasing sits in the message
      //    before it.
      const branch = ctx.sessionManager.getBranch();
      let finalText = "";
      let texted = 0;
      for (let i = branch.length - 1; i >= 0; i--) {
        const entry = branch[i];
        if (entry.type !== "message") continue;
        if (entry.message.role !== "assistant") continue;
        const text = textOf(entry.message.content);
        if (!text) continue;
        if (++texted > 5) break;
        if (COMPLETION.test(text)) {
          finalText = text;
          break;
        }
      }
      if (!finalText) return;

      // 2. The session's cwd must have uncommitted changes.
      const porcelain = await gitStatus(ctx.cwd);
      if (porcelain === null || porcelain.trim() === "") return;

      // 3. Same changeset as the last nudge for this session? Stay quiet.
      const key = ctx.sessionManager.getSessionFile() ?? "(in-memory session)";
      const hash = createHash("sha256").update(porcelain).digest("hex").slice(0, 16);
      if (lastNudged.get(key) === hash) return;
      if (lastNudged.size >= MAX_TRACKED_SESSIONS) lastNudged.clear();
      lastNudged.set(key, hash);

      const nudge = `Commit-message nudge.
The task appears complete and this repo has uncommitted changes. Use the
'generate-git-commit' skill: inspect git status / git diff and propose a
ONE-LINE commit message in a code block for the user. Do NOT stage, commit,
or push — proposing the message is the whole task.`;

      return {
        entries: [
          ...event.entries,
          {
            type: "custom_message",
            customType: "git-commit-nudge",
            display: true,
            content: nudge,
          },
        ],
        continue: true,
      };
    } catch {
      return; // a broken gate must never disturb the session
    }
  });
}
