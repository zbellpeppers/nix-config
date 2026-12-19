import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { execFile } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import os from "node:os";

// Settle-time gates. The git-commit-nudge extension was folded in here
// 2026-12-12: one settle handler, two independent gates, one shared
// capture-region exclusion.
//
// GATE 1 — self-review nudge: at the end of a run, if enough turns have
// passed since the LAST self-review for this session AND the new window
// shows learning signals (user corrections or repeated tool failures),
// inject a continuation that has the PARENT capture durable lessons
// inline: reflect on the window — the parent already holds it in context,
// so there is no transcript re-read — dedup-check against ai-memory, then
// route each lesson to exactly ONE place (a repo skill or ai-memory) and
// write it directly. The parent may ignore the nudge.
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
// new context only. A review that reported no changes doubles the
// interval for the next window (capped ×2); any productive review resets
// the streak. The watermark is stamped when the capture pass
// settles — after the review's own turns — so a review never counts
// toward, or triggers, its own next fire. Past BYPASS_ASSISTANT_TURNS
// assistant turns the learning-signal requirement is waived: a session
// that has done this much work has likely produced durable lessons even
// without a correction or tool friction.
//
// Answer handling (version-D nudge): the task answer is NOT reproduced — it
// already sits in the transcript above the nudge, so the capture only appends
// a one-line report (or "no changes"); the review can't swallow the answer.
//
// Gate 1 state is kept per session file (a pi-web process serves many
// sessions) and PERSISTED to a small JSON file, so a pi/pi-web restart
// does not reset the cadence: the next fire after a restart still knows
// the last review watermark. The file is versioned (v2: {version,
// watermarks}); the v2 driftPending map from the removed subagent design
// is read but no longer written.
//
// GATE 2 — git-commit nudge: when the agent settles after apparently
// completing a task (completion phrasing in one of the most recent
// assistant messages — tool-call-only messages are skipped, a turn can
// end on a tool call) AND the session's cwd has uncommitted changes,
// inject one continuation asking the agent to stage the relevant files,
// commit with a fitting one-line message, and push. Message-style rules
// are inlined in the nudge text (the generate-git-commit skill was removed
// 2026-12-12; its content folded in). Activation (./rebuild.nu) stays
// human-only.
//
// Anti-spam: the session branch is the durable state. We embed a hash of
// the porcelain output in each nudge and skip when (a) this changeset was
// already nudged in this session, (b) no assistant message newer than the
// last nudge signals completion, (c) fewer than
// MIN_TURNS_BETWEEN_NUDGES assistant turns passed since the last nudge,
// or (d) the only dirty files are machine-generated churn (cosmic
// settings, .pi/ runtime state) — a tree dirty only with churn never
// nudges. In-memory state does NOT survive pi-web's per-run extension
// instances (skill pi-config); branch entries do.
//
// Capture-region exclusion: turns produced by a self-review capture pass
// are review output, not task work, and the capture report line reads
// like task completion — so gate 2 skips every branch entry after the
// last self-review-nudge marker up to the next user message, in BOTH the
// interval count and the completion scan. Capture turns can therefore
// neither advance nor trigger the commit nudge.

const MIN_TURNS_BETWEEN_REVIEWS = 20; // hard interval since the last fire
const NO_CHANGE_PHRASE = "Self-review did not result in any necessary changes"; // the nudge's mandated no-change report; streak detection keys on it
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

interface SessionState {
  assistantTurns: number; // assistant turns at the last fire
  entryCount: number; // branch entries at the last fire (signal window)
  lineCount: number; // session-file lines at the last fire (watermark compat)
  ts: number; // epoch ms of the last fire (for watermark pruning)
  noChangeStreak?: number; // consecutive no-change reviews; doubles the interval, capped ×2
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
    mkdirSync(dirname(file), { recursive: true });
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
    noChangeStreak = 0,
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
      noChangeStreak,
    });
    saveState(lastReview);
  };

  pi.on("agent_before_settle", async (event, ctx) => {
    try {
      // Delegate/fusion child sessions inherit these gates; skip them.
      // pi 1.10 exposes no subagent discriminator on ExtensionContext, so
      // key off the child-process env markers pi-background-tasks sets
      // (isolated delegate children run --no-extensions and never reach
      // here at all).
      if (
        process.env.PI_BG_DELEGATE_TASK_ID ||
        process.env.PI_FUSION_SOURCE_POLICY_PATH
      )
        return;

      const entries = [...event.entries];
      const branch = ctx.sessionManager.getBranch();

      // ---- Gate 1: self-review capture ----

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
      // fall through to gate 2 (the capture turns sit inside the excluded
      // region there, so they neither advance nor trigger the commit nudge).
      let lastReviewNudgeIdx = -1;
      for (let i = branch.length - 1; i >= 0; i--) {
        const e = branch[i] as { type?: string; customType?: string };
        if (e.type === "custom_message" && e.customType === "self-review-nudge") {
          lastReviewNudgeIdx = i;
          break;
        }
      }
      const prev = lastReview.get(key);
      if (lastReviewNudgeIdx !== -1 && (!prev || prev.entryCount < lastReviewNudgeIdx)) {
        // Adaptive backoff: scan the capture region (post-nudge turns up
        // to the next user message) for the mandated no-change report;
        // productive (or ignored) reviews reset the streak.
        let captureEnd = branch.length;
        for (let i = lastReviewNudgeIdx + 1; i < branch.length; i++) {
          const e = branch[i] as { type?: string; message?: { role?: string } };
          if (e.type === "message" && e.message?.role === "user") {
            captureEnd = i;
            break;
          }
        }
        let noChange = false;
        for (let i = lastReviewNudgeIdx + 1; i < captureEnd; i++) {
          const e = branch[i] as {
            type?: string;
            message?: { role?: string; content?: unknown };
          };
          if (e.type !== "message" || e.message?.role !== "assistant") continue;
          if (textOf(e.message.content).includes(NO_CHANGE_PHRASE)) {
            noChange = true;
            break;
          }
        }
        const streak = noChange ? (prev?.noChangeStreak ?? 0) + 1 : 0;
        stamp(key, sessionFile, branch.length, assistant, streak);
      } else {
        const inWindow = assistant - (prev?.assistantTurns ?? 0);

        // Hard turn interval since the last fire (first fire: since
        // start); a no-change streak doubles it (capped ×2).
        const interval =
          MIN_TURNS_BETWEEN_REVIEWS * ((prev?.noChangeStreak ?? 0) > 0 ? 2 : 1);
        let fire = inWindow >= interval;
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

        if (fire) {
          // Emit the nudge and do NOT stamp: its branch entry is the durable
          // "capture pending" marker consumed at the next settle (post-capture
          // stamp), so this review's turns never count toward its own trigger.
          // No in-memory arming — it would not survive pi-web's per-run
          // instances. Gate 2 waits for the settle after the capture pass.

          const nudge = `Extension: Self-Review Nudge — injected context, not a user message.
Your task answer is already delivered above this nudge. Do NOT repeat it.

MANDATORY: memory_read_session_observations(session_id="current",
order="desc", limit=30). Page back only if the window is clearly longer.

Budget (caps, not targets): ≤5 memory_query, ≤25 tool calls. Do what the
window actually needs — the one-line report keeps the output short no
matter how much work you did.

Answer ALL THREE for the window since the last nudge:

Q1 — DURABLE LESSON? Any of these NOT already in a skill or memory page:
  • trial-and-error that produced a working procedure
  • a user correction
  • a tool quirk or limitation
  • a recurring pitfall
  • a newly used or assessed tool (what it does, when to reach for it)
  → If yes, capture it. Route by what it IS, not by rank:
    • changeable fact / state / quirk / "as of" value → MEMORY
      (auto-recall + embeddings surface it; it needs no skill)
    • repeatable procedure / how-to → SKILL
    • both → memory holds the fact, skill holds the procedure and
      points at it
    Route to EXACTLY ONE place. Never both.
    Memory writes: always pass workspace "default" explicitly, and the
      project for the session's starting cwd (${ctx.cwd}) — cwd-derived
      scope misresolves if you cd'd to a scratch dir for this work.

Q2 — STRUCTURAL DRIFT? Files added/moved/renamed/deleted that INDEX.md
  doesn't reflect?
  → If yes: fix INDEX.md inline, commit.

Q3 — SKILL HYGIENE? Any skill touched this window now over ~15 KB, or
  duplicating a lesson that lives elsewhere?
  → If yes: split, move bulk to references/, or dedup to a pointer.
  (Reactive: catches skills touched this window, not drift from earlier
  windows.)
  Any skill added/moved/renamed this window? Verify taxonomy compliance:
  <category>/<name> placement per skill create-skills (subject-vs-mechanism
  rule), a scopes.nix entry exists (eval lint enforces tree↔mapping), the
  INDEX.md line is updated, no flat skill dirs.

Already captured, or nothing durable → change nothing.

FINAL REPORT: one line per change (file/page + why), or exactly
"${NO_CHANGE_PHRASE}." Nothing else.`;

          entries.push({
            type: "custom_message",
            customType: "self-review-nudge",
            display: true,
            content: nudge,
          });
          // The capture pass owns this continuation; gate 2 re-evaluates
          // at the settle after it (capture turns excluded there).
          return { entries, continue: true };
        }
      }

      // ---- Gate 2: git-commit nudge ----

      // Durable guard state: every nudge we ever injected lives in the
      // branch (persisted in the session file). Collect their hashes and
      // find the newest one — completions are only counted AFTER it, so
      // handling a nudge can never queue another one.
      let lastCommitNudgeIdx = -1;
      const nudgedHashes = new Set<string>();
      for (let i = branch.length - 1; i >= 0; i--) {
        const entry = branch[i] as {
          type?: string;
          customType?: string;
          content?: unknown;
        };
        if (entry.type !== "custom_message" || entry.customType !== NUDGE_TYPE)
          continue;
        if (lastCommitNudgeIdx === -1) lastCommitNudgeIdx = i;
        const m = HASH_MARK.exec(textOf(entry.content));
        if (m) nudgedHashes.add(m[1]);
      }

      // Capture region: every entry after the last self-review-nudge
      // marker up to the next user message — the capture pass's own
      // turns. Review output is not task work: gate 2 skips it entirely.
      let captureEnd = -1;
      if (lastReviewNudgeIdx !== -1) {
        captureEnd = branch.length;
        for (let i = lastReviewNudgeIdx + 1; i < branch.length; i++) {
          const e = branch[i] as { type?: string; message?: { role?: string } };
          if (e.type === "message" && e.message?.role === "user") {
            captureEnd = i;
            break;
          }
        }
      }
      const inCapture = (i: number): boolean =>
        lastReviewNudgeIdx !== -1 && i > lastReviewNudgeIdx && i < captureEnd;

      // 0. Interval gate: enough assistant turns since the previous nudge
      //    (the first nudge of a session is ungated). Capture turns don't count.
      if (lastCommitNudgeIdx !== -1) {
        let since = 0;
        for (let i = branch.length - 1; i > lastCommitNudgeIdx; i--) {
          if (inCapture(i)) continue;
          const entry = branch[i];
          if (entry.type === "message" && entry.message.role === "assistant")
            since++;
        }
        if (since < MIN_TURNS_BETWEEN_NUDGES) return;
      }

      // 1. A recent assistant message (newer than the last nudge) must
      //    signal task completion. Skip tool-call-only messages: a turn
      //    often ends on a tool call with no text, and the completion
      //    phrasing sits in the message before it. Progress reports are
      //    scrubbed first so "step 3 of 5 done" doesn't read as finished.
      //    Capture-pass turns are skipped (see inCapture).
      let finalText = "";
      let texted = 0;
      for (let i = branch.length - 1; i > lastCommitNudgeIdx; i--) {
        if (inCapture(i)) continue;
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
files that belong to this change (git add <paths>; new files fully added,
not just git add -N; exclude machine-generated churn: .pi/ bg-job logs),
check the staged list belongs to this change, then craft a ONE-LINE
message: imperative mood, descriptive, ≤ ~72 chars, no body, no
"update files"-style filler; scope prefix (pi:, nix-config:) only when the
diff shows it. Multiple distinct intents → separate commits, run them one
at a time. Then git commit -m '<message>' and git push.
If git commit or git push hangs (GPG signing/auth blocked on a passphrase
with no reachable pinentry), kill the hung gpg/git processes and report it —
the user signs manually. Never retry with --no-gpg-sign.`;

      entries.push({
        type: "custom_message",
        customType: NUDGE_TYPE,
        display: true,
        content: nudge,
      });
      return { entries, continue: true };
    } catch {
      return; // a broken gate must never disturb the session
    }
  });
}