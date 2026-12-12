import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import os from "node:os";

// Self-review nudge: at the end of a run, if enough turns have passed
// since the LAST self-review for this session AND the new window shows
// learning signals (user corrections or repeated tool failures), inject
// a continuation that has the PARENT capture durable lessons inline:
// reflect on the window — the parent already holds it in context, so
// there is no transcript re-read — dedup-check against ai-memory, then
// route each lesson to exactly ONE place (a repo skill or ai-memory)
// and write it directly. The parent may ignore the nudge.
//
// This replaced a subagent-spawning design (2026-12-11): the review's
// purpose is CAPTURE, not audit — the parent is the best-informed agent
// for it (it holds the window plus the reasoning that never made it into
// the transcript), and the old design made the parent do the assessment
// while the reviewer re-derived the same window from the transcript
// file. The pi-subagents dependency — single-consumer here — was removed
// with it, along with the git-drift detection that watched the reviewer's
// lifecycle bus (an inline review has no separate run to snapshot; the
// capture pass commits and pushes its OWN limited edits — skill patches,
// INDEX.md fixes — but never rebuilds and never uses sudo).
//
// Cadence: no once-per-session cap. A review can only fire
// MIN_TURNS_BETWEEN_REVIEWS assistant turns after the previous one
// (the first one after session start), so long sessions that span
// several compactions get reviewed repeatedly, each pass scoped to the
// new context only. The watermark is stamped when the capture pass
// settles — after the review's own turns — so a review never counts
// toward, or triggers, its own next fire. Past BYPASS_ASSISTANT_TURNS
// assistant turns the learning-signal requirement is waived: a session
// that has done this much work has likely produced durable lessons even
// without a correction or tool friction.
//
// State is kept per session file (a pi-web process serves many sessions)
// and PERSISTED to a small JSON file, so a pi/pi-web restart does not
// reset the cadence: the next fire after a restart still knows the last
// review watermark. The file is versioned (v2: {version, watermarks});
// the v2 driftPending map from the removed subagent design is read but
// no longer written.

const MIN_TURNS_BETWEEN_REVIEWS = 20; // hard interval since the last fire
const MIN_FIRST_ASSISTANT_TURNS = 8; // first fire needs a real session
const MIN_USER_MESSAGES = 2; // skip single-shot sessions (first fire only)
const MIN_FAILED_TOOLS = 3; // repeated friction in the window
const BYPASS_ASSISTANT_TURNS = 40; // peak assistant turns at which the learning-signal requirement is waived
const MAX_TRACKED_SESSIONS = 200; // prune stale state in long-lived processes
const WATERMARK_MAX_AGE_MS = 7 * 24 * 60 * 60 * 1000; // drop watermarks older than a week
const WATERMARK_FILE = join(
  os.homedir(),
  ".pi",
  "agent",
  "self-review-watermarks.json",
);
const CORRECTION =
  /\b(remember this|don'?t (?:do|use|run)|stop doing|that'?s (?:wrong|not)|no,? (?:that|use|it)|actually,? (?:it|we|use|the)|correct(ed)? (?:me|us|the|this))\b/i;

interface SessionState {
  assistantTurns: number; // assistant turns at the last fire
  entryCount: number; // branch entries at the last fire (signal window)
  lineCount: number; // session-file lines at the last fire (watermark compat)
  ts: number; // epoch ms of the last fire (for watermark pruning)
}

function loadState(file = WATERMARK_FILE): Map<string, SessionState> {
  const watermarks = new Map<string, SessionState>();
  try {
    const raw = JSON.parse(readFileSync(file, "utf8")) as Record<string, unknown>;
    if (!raw || typeof raw !== "object") return watermarks;
    if (raw.version === 2) {
      const w = raw.watermarks;
      if (w && typeof w === "object")
        for (const [key, state] of Object.entries(w as Record<string, SessionState>))
          if (state && typeof state === "object") watermarks.set(key, state);
      // v2 driftPending (the removed subagent design) is intentionally ignored.
      return watermarks;
    }
    // legacy: the top-level mapping IS the watermark map
    for (const [key, state] of Object.entries(raw))
      if (state && typeof state === "object") watermarks.set(key, state as SessionState);
    return watermarks;
  } catch {
    return new Map(); // missing/corrupt file = no history
  }
}

function saveState(watermarks: Map<string, SessionState>, file = WATERMARK_FILE): void {
  try {
    const now = Date.now();
    for (const [key, state] of watermarks) {
      if (now - state.ts > WATERMARK_MAX_AGE_MS) watermarks.delete(key);
    }
    if (watermarks.size > MAX_TRACKED_SESSIONS) {
      // Keep the most recent MAX_TRACKED_SESSIONS watermarks.
      const sorted = [...watermarks.entries()].sort((a, b) => b[1].ts - a[1].ts);
      for (const [key] of sorted.slice(MAX_TRACKED_SESSIONS)) watermarks.delete(key);
    }
    writeFileSync(
      file,
      JSON.stringify(
        {
          version: 2,
          watermarks: Object.fromEntries(watermarks),
        },
        null,
        1,
      ) + "\n",
    );
  } catch {
    // Persistence is best-effort; a failed write only loses cadence memory.
  }
}

function textOf(content: unknown): string {
  if (typeof content === "string") return content;
  if (Array.isArray(content))
    return content
      .map((b) =>
        b && typeof b === "object" && "text" in b
          ? String((b as { text: unknown }).text)
          : "",
      )
      .join(" ");
  return "";
}

export default function (pi: ExtensionAPI) {
  const lastReview = loadState();

  const stamp = (
    key: string,
    sessionFile: string,
    branchLength: number,
    assistant: number,
  ): void => {
    // The parent captures inline and does not read the transcript file —
    // the line count is kept only for watermark schema stability.
    let lineCount = branchLength;
    try {
      lineCount = readFileSync(sessionFile, "utf8").split("\n").filter((l) => l !== "").length;
    } catch {
      /* in-memory session: fall back to the branch index */
    }
    lastReview.set(key, {
      assistantTurns: assistant,
      entryCount: branchLength,
      lineCount,
      ts: Date.now(),
    });
    saveState(lastReview);
  };

  pi.on("agent_before_settle", async (event, ctx) => {
    try {
      if (typeof ctx.isSubagentInfo === "function" && ctx.isSubagentInfo())
        return;

      const entries = [...event.entries];

      const branch = ctx.sessionManager.getBranch();
      const sessionFile =
        ctx.sessionManager.getSessionFile() ?? "(in-memory session)";
      const key = sessionFile;

      let assistant = 0;
      let user = 0;
      for (const entry of branch) {
        if (entry.type !== "message") continue;
        if (entry.message.role === "assistant") assistant++;
        else if (entry.message.role === "user") user++;
      }

      // Durable pending detection: the last self-review-nudge entry in the
      // branch is the marker. If it postdates the last watermark stamp, this
      // settle is that nudge's capture completing -> stamp post-capture and
      // skip the gate, so the review's own turns neither count toward nor
      // re-trigger the next review. In-memory state does NOT survive pi-web's
      // per-run extension instances (skill pi-config; git-commit-nudge); the
      // branch does — the same rule that extension follows.
      let lastNudgeIdx = -1;
      for (let i = branch.length - 1; i >= 0; i--) {
        const e = branch[i] as { type?: string; customType?: string };
        if (e.type === "custom_message" && e.customType === "self-review-nudge") {
          lastNudgeIdx = i;
          break;
        }
      }
      const prev = lastReview.get(key);
      if (lastNudgeIdx !== -1 && (!prev || prev.entryCount < lastNudgeIdx)) {
        stamp(key, sessionFile, branch.length, assistant);
        return;
      }
      const inWindow = assistant - (prev?.assistantTurns ?? 0);

      // Hard turn interval since the last fire (first fire: since start).
      let fire = inWindow >= MIN_TURNS_BETWEEN_REVIEWS;
      if (
        fire &&
        !prev &&
        (assistant < MIN_FIRST_ASSISTANT_TURNS || user < MIN_USER_MESSAGES)
      )
        fire = false;

      if (fire) {
        // Learning signals, counted only over the window since the last
        // fire — old friction must not re-trigger a review. The bypass is
        // session-wide: the live branch count IS the peak assistant-turn
        // count (the session file is append-only), so no persistent peak
        // counter is needed.
        const windowStart = prev?.entryCount ?? 0;
        let failed = 0;
        let correction = false;
        for (let i = windowStart; i < branch.length; i++) {
          const entry = branch[i];
          if (entry.type !== "message") continue;
          const m = entry.message;
          if (m.role === "user" && CORRECTION.test(textOf(m.content)))
            correction = true;
          else if (m.role === "toolResult" && m.isError) failed++;
        }
        fire =
          correction ||
          failed >= MIN_FAILED_TOOLS ||
          assistant >= BYPASS_ASSISTANT_TURNS;
      }

      if (!fire) return;

      // Emit the nudge and do NOT stamp: its branch entry is the durable
      // "capture pending" marker consumed at the next settle (post-capture
      // stamp), so this review's turns never count toward its own trigger.
      // No in-memory arming — it would not survive pi-web's per-run instances.

      const nudge = `Self-review nudge (periodic).

This is a CAPTURE pass, not an audit. Stop and reflect on the window since
the last nudge: did you do anything from scratch — a procedure that took
trial and error, a correction the user gave, a tool/environment quirk, a
recurring pitfall — that is NOT already captured in memory or the skills?
If so, save it so the work is not duplicated later. The window is already
in your context; you do NOT need to re-read the transcript file.

STEP 1 — REFLECT (bounded: at most 2 memory_query calls for the dedup check;
no file edits yet). Skim your own context for what this window produced:
corrections, friction, discoveries, and any files added/moved/renamed/
deleted anywhere in the config. For anything durable you spot, run memory_query
to check it is not already captured.

STEP 2 — ROUTE on what the reflection found:
• Nothing durable, or everything already captured → reply one line
  ("self-review: nothing new") and stop. Do not elaborate.
• Structural file drift but no durable lesson → fix INDEX.md yourself, inline:
  compare git status/diff against the entries and adjust the one-line-per-file
  lines to match. Commit the fix per rule E, then reply "self-review: nothing
  new".
• Something durable AND not already captured → capture it YOURSELF, inline.
  Do not spawn anything. Route each lesson to EXACTLY ONE place (never both):
    - "How to do this class of task" → a skill.
    - Durable facts about the user, this machine, or current operational state
      → ai-memory.

CAPTURE RULES — you are doing this yourself (no subagent):

A. Extract only durable, reusable lessons. Do NOT capture:
   • Environment-dependent failures (missing binaries, "command not found",
     unconfigured credentials) — capture the FIX, never "X does not work".
   • Negative claims about tools or features — they harden into refusals.
   • Transient errors that resolved before the session ended — capture the
     retry pattern, not the failure.
   • One-off task narratives — a specific removal/migration/decision is not
     a class of work.
   • Unresolved failures — do NOT write dead ends up as guidance. Say
     "Nothing to save", or capture ONLY an independently verified alternative.

B. Skill updates — preference ladder, earliest fit wins:
   1. Patch a skill that was loaded or consulted during the window.
   2. Patch an existing umbrella skill. Skills live at
      ~/nix-config/home-manager/king/pi/skills/<category>/<name>/SKILL.md
      (some flat at skills/<name>/). ~/.pi/agent/skills/ is READ-ONLY
      (nix-store symlinks): never write there. List existing skill dirs and
      their descriptions first.
   3. Never create per-session or per-incident skills/support files. A new
      skill name MUST be class-level — not an error string, codename, or
      "fix-X-today" artifact. If the name only makes sense for today's task,
      it is wrong: fall back to 1 or 2.
   Read-before-write: read a SKILL.md in full before patching it; content
   quoted from the transcript does not count. NEVER delete a skill during a
   review — note overlaps in your report instead.

C. INDEX.md maintenance: ~/nix-config/INDEX.md is the one-line-per-entry repo
   map. If this window added/removed/moved/renamed ANY FILES — or your step-B
   changes alter the map — update only the affected entries, keeping the
   one-line-per-entry format. If nothing structural changed, leave it alone.

D. Memory writes — use the ai-memory MCP tools you hold directly (no CLI
   recipe needed; the subagent recipe existed only because children lack MCP
   tools): memory_query (dedup BEFORE writing), memory_read_page,
   memory_write_page. memory_write_page takes path + body; the title derives
   from the first "# H1" line in the body (pass no separate title). ALWAYS
   pass workspace "default" and project "zbellpeppers-nix-config" explicitly —
   implicit scope resolves to the wrong project; verify the echoed path. Read
   ~/nix-config/home-manager/king/pi/skills/nix/ai-memory/SKILL.md first for
   page-writing rules (kinds, tiers, pinned decisions). Deletions are rare —
   only if you hold a delete tool; otherwise list the candidate in your report.

E. Git rules in ~/nix-config: run git add -N for anything new; you MAY git
   commit and push ONLY the files this capture pass changed (skill patches,
   INDEX.md fixes — nothing else; leave unrelated dirty files unstaged).
   NEVER run ./rebuild.sh, never sudo.

F. Budget and report: keep the capture tight. "Nothing to save" is real but
   should NOT be the default. Final report: each file changed/created with a
   one-line rationale, every ai-memory page written, and a reminder that
   ./rebuild.sh is required to activate changes.`;

      entries.push({
        type: "custom_message",
        customType: "self-review-nudge",
        display: true,
        content: nudge,
      });
      return { entries, continue: true };
    } catch {
      return; // a broken gate must never disturb the session
    }
  });
}
