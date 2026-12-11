import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { execFile } from "node:child_process";

// Git commit nudge: when the agent settles after apparently completing a
// task (completion phrasing in one of the most recent assistant messages —
// tool-call-only messages are skipped, a turn can end on a tool call)
// AND the session's cwd has
// uncommitted changes, inject one continuation asking the agent to stage the
// relevant files, commit with a fitting one-line message, and push. The
// generate-git-commit skill covers message style. Activation
// (./rebuild.xsh) stays human-only.
//
// Anti-spam: the session branch is the durable state. We embed a hash of
// the porcelain output in each nudge and skip when (a) this changeset was
// already nudged in this session, (b) no assistant message newer than
// the last nudge signals completion, (c) fewer than MIN_TURNS_BETWEEN_
// NUDGES assistant turns passed since the last nudge, or (d) the only
// dirty files are machine-generated churn (cosmic settings, .pi/ runtime
// state) — a tree dirty only with churn never nudges. In-memory state does
// NOT survive pi-web's per-run extension instances; branch entries do.

import { createHash } from "node:crypto";

const COMPLETION =
  /\b(done|complete[d]?|finished|wrapped up|landed|activated|shipped|all (?:tests?|checks?|builds?|verifications?) (?:pass|passed))\b/i;

// Progress reports ("step 3 of 5 done", "2/3 complete") restate work in
// progress and must not read as task completion — scrub them from the
// candidate text before testing COMPLETION.
const PROGRESS =
  /\b(?:step\s+)?\d+\s*(?:of|\/)\s*\d+\s+(?:done|complete[d]?|finished)\b|\bstep\s+\d+\s+(?:done|complete[d]?|finished)\b/i;

// Porcelain lines matching these are machine-generated churn: never count
// toward "uncommitted changes", never enter the changeset hash.
export const CHURN = [/cosmic-settings\.json$/, /(^|\/)\.pi\//];

// Porcelain v1: 2 status chars + space + path (renames: "old -> new").
// Churn must be tested against the path, not the raw line — "?? .pi/"
// would otherwise dodge the (^|/) anchor. Exported for churn.test.ts.
export const pathOf = (l: string): string => l.slice(3).split(" -> ").pop()!;

const MIN_TURNS_BETWEEN_NUDGES = 8; // assistant turns since the last nudge (first nudge ungated)

const NUDGE_TYPE = "git-commit-nudge";
const HASH_MARK = /\[nudge:([0-9a-f]{16})\]/;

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
  pi.on("agent_before_settle", async (event, ctx) => {
    try {
      if (typeof ctx.isSubagentInfo === "function" && ctx.isSubagentInfo()) return;

      const branch = ctx.sessionManager.getBranch();

      // Durable guard state: every nudge we ever injected lives in the
      // branch (persisted in the session file). Collect their hashes and
      // find the newest one — completions are only counted AFTER it, so
      // handling a nudge can never queue another one.
      let lastNudgeIdx = -1;
      const nudgedHashes = new Set<string>();
      for (let i = branch.length - 1; i >= 0; i--) {
        const entry = branch[i] as {
          type?: string;
          customType?: string;
          content?: unknown;
        };
        if (entry.type !== "custom_message" || entry.customType !== NUDGE_TYPE) continue;
        if (lastNudgeIdx === -1) lastNudgeIdx = i;
        const m = HASH_MARK.exec(textOf(entry.content));
        if (m) nudgedHashes.add(m[1]);
      }

      // 0. Interval gate: enough assistant turns since the previous nudge
      //    (the first nudge of a session is ungated).
      if (lastNudgeIdx !== -1) {
        let since = 0;
        for (let i = branch.length - 1; i > lastNudgeIdx; i--) {
          const entry = branch[i];
          if (entry.type === "message" && entry.message.role === "assistant") since++;
        }
        if (since < MIN_TURNS_BETWEEN_NUDGES) return;
      }

      // 1. A recent assistant message (newer than the last nudge) must
      //    signal task completion. Skip tool-call-only messages: a turn
      //    often ends on a tool call with no text, and the completion
      //    phrasing sits in the message before it. Progress reports are
      //    scrubbed first so "step 3 of 5 done" doesn't read as finished.
      let finalText = "";
      let texted = 0;
      for (let i = branch.length - 1; i > lastNudgeIdx; i--) {
        const entry = branch[i];
        if (entry.type !== "message") continue;
        if (entry.message.role !== "assistant") continue;
        const text = textOf(entry.message.content);
        if (!text) continue;
        if (++texted > 5) break;
        if (COMPLETION.test(text.replace(PROGRESS, " "))) {
          finalText = text;
          break;
        }
      }
      if (!finalText) return;

      // 2. The session's cwd must have commit-worthy uncommitted changes:
      //    churn-only trees (cosmic settings, .pi/) get no nudge.
      const porcelain = await gitStatus(ctx.cwd);
      if (porcelain === null) return;
      const real = porcelain
        .split("\n")
        .filter((l) => l.trim() !== "")
        .filter((l) => !CHURN.some((re) => re.test(pathOf(l))))
        .join("\n");
      if (real === "") return;

      // 3. Already nudged for this exact changeset in this session? Stay
      //    quiet (durable across extension-instance restarts).
      const hash = createHash("sha256").update(real).digest("hex").slice(0, 16);
      if (nudgedHashes.has(hash)) return;

      const nudge = `Commit nudge [nudge:${hash}]
The task appears complete and this repo has uncommitted changes. Stage the
files that belong to this change (git add; exclude machine-generated churn:
.pi/ bg-job logs), craft a
ONE-LINE commit message that fits the diff (see the generate-git-commit
skill for style), then git commit -m '<message>' and git push.
If git commit or git push hangs (GPG signing/auth blocked on a passphrase
with no reachable pinentry), kill the hung gpg/git processes and report it —
the user signs manually. Never retry with --no-gpg-sign.`;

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
