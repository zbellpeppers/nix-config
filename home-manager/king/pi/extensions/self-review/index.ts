import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import os from "node:os";

// Self-review nudge: at the end of a run, if enough turns have passed
// since the LAST self-review for this session AND the new window shows
// learning signals (user corrections or repeated tool failures), inject a
// continuation that FIRST asks the parent to gate the review itself: a
// bounded self-assessment (memory check against ai-memory, hard tool-call
// cap, no transcript reads) decides whether a self-review subagent would
// actually gain something substantive. The parent may ignore the nudge.
// Only when the gate passes does it spawn the review subagent, which
// reads only the transcript since the last review and patches/creates
// skills in the nix-config repo (the only writable location —
// ~/.pi/agent/skills is a read-only nix-store symlink farm). The gate has
// three outcomes: ignore (nothing new), fix INDEX.md inline for structural
// drift with no skill-worthy lessons (no spawn), or pick ONE of three
// reviewer scopes — skills only, memory only, or both — and spawn the
// review subagent with the matching scope block pasted on top (ported
// from the hermes self-review plugin's parent-gated three-scope fork).
//
// Cadence: no once-per-session cap. A review can only fire
// MIN_TURNS_BETWEEN_REVIEWS assistant turns after the previous one (the
// first one after session start), so long sessions that span several
// compactions get reviewed repeatedly, each pass scoped to the new
// context only. Past BYPASS_ASSISTANT_TURNS assistant turns the
// learning-signal requirement is waived: a session that has done this much
// work has likely produced durable lessons even without a correction or
// tool friction.
//
// Git drift detection: the review subagent runs with full git credentials,
// so the NEVER-commit rule is prompt-only. The extension watches the
// pi-subagents lifecycle bus (subagent:async-started / async-complete):
// dispatch of the labeled review run snapshots HEAD + origin/main (the
// baseline persists with the watermark, so a restart mid-review keeps it),
// completion re-checks, and any movement surfaces to the parent as a
// facts-only report — detection only, the user decides what the reviewer's
// commits mean. A concurrent legitimate commit trips the report too; the
// commit list makes attribution obvious.
//
// State is kept per session file (a pi-web process serves many sessions)
// and PERSISTED to a small JSON file, so a pi/pi-web restart does not
// reset the cadence: the next fire after a restart still knows the last
// review watermark and scopes the window correctly. The file is versioned
// (v2: {version, watermarks, driftPending}); an unversioned top-level map
// migrates as the legacy watermark map.

const MIN_TURNS_BETWEEN_REVIEWS = 15; // hard interval since the last fire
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

// Git drift detection: the repo the reviewer prompts name + the pi-subagents
// lifecycle channels. REVIEW_LABEL is the nudge's spawn label — the only
// dispatch match (the task text is redacted on the bus, the label is not).
const REPO = join(os.homedir(), "nix-config");
const GIT_TIMEOUT_MS = 10_000;
const REVIEW_LABEL = "session self-review";

interface SessionState {
  assistantTurns: number; // assistant turns at the last fire
  entryCount: number; // branch entries at the last fire (signal window)
  lineCount: number; // session-file lines at the last fire (reviewer window)
  ts: number; // epoch ms of the last fire (for watermark pruning)
}

interface DriftSnapshot {
  runId: string; // pi-subagents async run id of the dispatched review
  head: string; // HEAD sha at dispatch
  upstream: string | null; // origin/main sha at dispatch (null = unreachable)
  ts: number; // epoch ms of the dispatch snapshot (for pruning)
}

function loadState(file = WATERMARK_FILE): {
  watermarks: Map<string, SessionState>;
  driftPending: Map<string, DriftSnapshot>;
} {
  const watermarks = new Map<string, SessionState>();
  const driftPending = new Map<string, DriftSnapshot>();
  try {
    const raw = JSON.parse(readFileSync(file, "utf8")) as Record<string, unknown>;
    if (!raw || typeof raw !== "object") return { watermarks, driftPending };
    if (raw.version === 2) {
      const w = raw.watermarks;
      if (w && typeof w === "object")
        for (const [key, state] of Object.entries(w as Record<string, SessionState>))
          if (state && typeof state === "object") watermarks.set(key, state);
      const d = raw.driftPending;
      if (d && typeof d === "object")
        for (const [key, snap] of Object.entries(d as Record<string, DriftSnapshot>))
          if (
            snap &&
            typeof snap === "object" &&
            typeof snap.runId === "string" &&
            typeof snap.head === "string" &&
            typeof snap.ts === "number"
          )
            driftPending.set(key, snap);
      return { watermarks, driftPending };
    }
    // legacy: the top-level mapping IS the watermark map
    for (const [key, state] of Object.entries(raw))
      if (state && typeof state === "object") watermarks.set(key, state as SessionState);
    return { watermarks, driftPending };
  } catch {
    return { watermarks: new Map(), driftPending: new Map() }; // missing/corrupt file = no history
  }
}

function saveState(
  watermarks: Map<string, SessionState>,
  driftPending: Map<string, DriftSnapshot>,
  file = WATERMARK_FILE,
): void {
  try {
    const now = Date.now();
    for (const [key, state] of watermarks) {
      if (now - state.ts > WATERMARK_MAX_AGE_MS) watermarks.delete(key);
    }
    for (const [key, snap] of driftPending) {
      if (now - snap.ts > WATERMARK_MAX_AGE_MS) driftPending.delete(key);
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
          driftPending: Object.fromEntries(driftPending),
        },
        null,
        1,
      ) + "\n",
    );
  } catch {
    // Persistence is best-effort; a failed write only loses cadence memory.
  }
}

function git(...args: string[]): string | null {
  try {
    const out = execFileSync("git", ["-C", REPO, ...args], {
      timeout: GIT_TIMEOUT_MS,
      encoding: "utf8",
      stdio: ["ignore", "pipe", "ignore"],
    });
    return out.trim() || null;
  } catch {
    return null;
  }
}

function gitSnapshot(): { head: string; upstream: string | null } | null {
  const head = git("rev-parse", "HEAD");
  if (!head) return null; // repo unreachable: no baseline, no detection
  return { head, upstream: git("rev-parse", "origin/main") };
}

// Facts-only drift report (hermes 0.2.4 shape). No revert is prescribed —
// the user decides what the reviewer's commits mean.
function buildDriftReport(snap: DriftSnapshot): string | null {
  const after = gitSnapshot();
  if (!after) return null;
  const headMoved = after.head !== snap.head;
  const upstreamMoved = after.upstream !== snap.upstream;
  const facts: string[] = [];
  if (headMoved) {
    facts.push(`HEAD moved ${snap.head.slice(0, 8)} -> ${after.head.slice(0, 8)}`);
    const commits = git("log", "--oneline", "--max-count=10", `${snap.head}..${after.head}`);
    if (commits) facts.push(`new commits:\n${commits}`);
    if (upstreamMoved && after.upstream === after.head)
      facts.push("pushed to origin/main");
  } else if (upstreamMoved) {
    facts.push(
      "origin/main moved without a local commit (external push or fetch — not necessarily the reviewer)",
    );
  }
  if (!facts.length) return null;
  return (
    "Self-review git drift notice — the review subagent for this session ran " +
    `git commands that moved refs:\n${facts.join("\n")}\n` +
    "Report this to the user. No revert is prescribed — they decide what the " +
    "reviewer's commits mean."
  );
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
  const { watermarks: lastReview, driftPending } = loadState();
  // session key -> pending git drift report, derived from the persisted
  // snapshot when the review run completes; consumed at the owner's next
  // settle. Memory-only: a replayed completion rebuilds it from driftPending.
  const driftReports = new Map<string, string>();

  // --- git drift detection (pi-subagents lifecycle bus) ------------------
  pi.events.on("subagent:async-started", (data) => {
    try {
      const p = data as {
        agent?: unknown;
        description?: unknown;
        id?: unknown;
        sessionId?: unknown;
      };
      if (!p || p.agent !== "delegate" || p.description !== REVIEW_LABEL) return;
      if (typeof p.id !== "string" || typeof p.sessionId !== "string") return;
      const runId = p.id;
      const sessionId = p.sessionId;
      const snap = gitSnapshot();
      if (!snap) return;
      driftPending.set(sessionId, {
        runId,
        head: snap.head,
        upstream: snap.upstream,
        ts: Date.now(),
      });
      saveState(lastReview, driftPending);
    } catch {
      // drift detection must never disturb the session
    }
  });

  pi.events.on("subagent:async-complete", (data) => {
    try {
      const runId = (data as { runId?: unknown })?.runId;
      if (typeof runId !== "string") return;
      for (const [key, snap] of driftPending) {
        if (snap.runId !== runId) continue;
        const report = buildDriftReport(snap);
        if (report) {
          driftReports.set(key, report); // consumed at the owner's next settle
        } else {
          driftPending.delete(key); // reviewer clean; window closed
        }
        saveState(lastReview, driftPending);
        return;
      }
    } catch {
      // drift detection must never disturb the session
    }
  });

  pi.on("agent_before_settle", async (event, ctx) => {
    try {
      if (typeof ctx.isSubagentInfo === "function" && ctx.isSubagentInfo())
        return;

      const entries = [...event.entries];
      let cont = false;

      // Deliver a pending git drift report for THIS session: the review
      // run completed and refs moved since its dispatch.
      const driftKey =
        ctx.sessionManager.getSessionFile() ?? ctx.sessionManager.getSessionId();
      const report = driftKey ? driftReports.get(driftKey) : undefined;
      if (report && driftKey) {
        driftReports.delete(driftKey);
        driftPending.delete(driftKey);
        saveState(lastReview, driftPending);
        entries.push({
          type: "custom_message",
          customType: "self-review-git-drift",
          display: true,
          content: report,
        });
        cont = true;
      }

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

      const prev = lastReview.get(key);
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
        // counter is needed (hermes needs one — its history shrinks on
        // compaction and its session ids rotate).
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
        // Fire: record the watermark for the next interval (persisted).
        // The reviewer reads the FILE, whose lines include the session
        // header and non-tree entries, so the window start must be a file
        // line count, not a branch index. Counting lines here keeps the
        // transcript out of the parent's context.
        let lineCount = branch.length;
        try {
          lineCount = readFileSync(sessionFile, "utf8").split("\n").filter((l) => l !== "").length;
        } catch {
          /* in-memory session: fall back to the branch index */
        }
        lastReview.set(key, {
          assistantTurns: assistant,
          entryCount: branch.length,
          lineCount,
          ts: Date.now(),
        });
        saveState(lastReview, driftPending);
      }
      if (!fire) {
        if (cont) return { entries, continue: true };
        return;
      }

      // Watermarks written before lineCount existed lack it; degrade to
      // the old branch-index behavior for those.
      const firstLine = (prev?.lineCount ?? prev?.entryCount ?? 0) + 1;

      const nudge = `Self-review nudge (periodic).

STEP 1 — ASSESS (bounded: at most 2 tool calls for the assessment itself,
no transcript reads, no file edits yet). Skim your own context for what
this window produced: corrections, friction, discoveries, and any files
added/moved/renamed/deleted anywhere in the config. For anything durable
you spot, run at most two memory_query calls over its salient phrases to
check it is not already captured in memory or the skills.

STEP 2 — ROUTE on what the assessment found:
• Nothing durable, or everything already captured in memory or the
  skills → IGNORE this nudge: reply with one line ("self-review: nothing
  new") and stop. Do not spawn anything, do not elaborate.
• Structural file drift but no skill-worthy lessons → fix INDEX.md
  yourself, inline: compare git status/diff against the entries and add
  or adjust the one-line-per-file lines to match. No subagent, no commit,
  then reply "self-review: nothing new".
• Something durable AND not already captured in memory or the skills →
  pick ONE scope and spawn ONE async subagent with agent 'delegate' (the
  lightweight builtin that inherits the parent model; there is no
  'default' agent) and label "session self-review". Its task = ONE scope
  block from below, pasted verbatim as the first lines, followed by the
  exact REVIEWER TASK below. Then tell the user in one line which scope
  was dispatched and stop — do not do the review yourself.

SCOPE BLOCKS — the reviewer runs with exactly ONE of these three contexts:

[skills]
SCOPE: SKILLS ONLY — you may add or update skills in the repo skill tree
(task steps 4-5). Do NOT write ai-memory: list memory candidates in your
final report instead.

[memory]
SCOPE: MEMORY ONLY — you may create or delete ai-memory pages (task step
6, the MEMORY RECIPE). Do NOT edit or create files in the repo skill
tree, INDEX.md, or anywhere under ~/nix-config — report skill and INDEX
candidates in your final report instead.

[both]
SCOPE: SKILLS + MEMORY — you may add or update skills (task steps 4-5)
AND create/delete ai-memory pages (task step 6). Route each lesson to
exactly one place (step 3).

--- REVIEWER TASK ---
You are a self-review agent for this pi installation. The parent session
ran a bounded assessment and chose your scope — the SCOPE block at the
top of your task.
0. FIRST, read these two skills in full and follow them for everything below:
   - ~/nix-config/home-manager/king/pi/skills/pi/pi-config/SKILL.md
   - ~/nix-config/home-manager/king/pi/skills/pi/create-skills/SKILL.md
1. Read the session transcript at ${sessionFile} (JSON lines; roles: user / assistant / toolResult).
   START AT LINE ${firstLine} of the file — everything before it was already
   reviewed by an earlier self-review. Consider ONLY content from that line
   onward; do not re-extract lessons from the earlier part.
2. Extract only durable, reusable lessons: procedures that took trial and error,
   corrections the user gave, tool or environment quirks, recurring pitfalls.
   Do NOT capture (these become persistent self-imposed constraints that bite
   later when the environment changes):
   • Environment-dependent failures (missing binaries, "command not found",
     unconfigured credentials, fresh-install errors) — capture the FIX, never
     "X does not work".
   • Negative claims about tools or features — they harden into refusals cited
     against yourself for months after the problem was fixed.
   • Transient errors that resolved before the session ended; if a retry worked,
     the lesson is the retry pattern, not the failure.
   • One-off task narratives — a specific removal/migration/decision is not a
     class of work that warrants a skill.
   • Unresolved failures: if no working method was found, do NOT write the
     attempts up as guidance. Say "Nothing to save", or capture ONLY an
     independently verified alternative — never the dead ends.
3. Route each lesson to EXACTLY ONE place (never both — duplication is how a
   memory page ends up restating a SKILL.md until both hit their limits):
   • "How to do this class of task" → a skill (step 4, when your scope
     allows skill work).
   • Durable facts about the user, this machine, or current operational state
     → ai-memory (when your scope allows it — the MEMORY RECIPE section
     below; otherwise list memory candidates in your final report).
4. Skill updates — preference ladder, earliest fit wins (only when your
   scope allows skill work):
   1. Patch a skill that was loaded or consulted during the window.
   2. Patch an existing umbrella skill. Skills live in the nix-config repo at
      ~/nix-config/home-manager/king/pi/skills/<category>/<name>/SKILL.md
      (some flat at skills/<name>/). ~/.pi/agent/skills/ is READ-ONLY
      (nix-store symlinks): never write there. List the existing skill
      directories and their descriptions first.
   3. Never create per-session or per-incident skills/support files. A new
      skill name MUST be class-level — not an error string, codename, or
      "fix-X-today" artifact. If the name only makes sense for today's task,
      it is wrong: fall back to 1 or 2.
   Read-before-write: read a SKILL.md in full before patching it; content
   quoted from the transcript does not count. NEVER delete a skill during a
   review — note overlaps in your report instead (consolidation is a separate
   pass).
5. INDEX.md maintenance (only when your scope allows repo edits):
   ~/nix-config/INDEX.md is the one-line-per-entry repo map. If this
   window added, removed, moved, or renamed ANY FILES in the
   config — or your step-4 changes alter the map — update only the affected
   entries, keeping the one-line-per-entry format. If nothing structural
   changed, leave it alone.
6. MEMORY RECIPE (only when your scope includes memory) — you hold no MCP
   tools; write memory through the ai-memory CLI over bash:
   • Invoke as: ai-memory call TOOL 'JSON' — the CLI finds the server
     (127.0.0.1:49374) and its bearer token automatically; do NOT pass
     --data-dir.
   • All memory access goes through "call" with one JSON object:
     memory_query (duplicate check BEFORE writing), memory_read_page,
     memory_write_page, memory_delete_page. The write-page / delete-page
     CLI subcommands are root-only on this server (403 in multi-user
     mode) — never use them.
   • ALWAYS pass workspace "default" and project "zbellpeppers-nix-config"
     explicitly in the JSON — implicit scope resolves to the wrong
     project; the response echoes the resolved path — verify it.
   • Multi-line bodies: build the JSON with jq or python json.dumps,
     never hand-escape newlines.
   • Read ~/nix-config/home-manager/king/pi/skills/nix/ai-memory/SKILL.md
     first for the page-writing rules (title = first # H1 line, kinds,
     tiers, pinned decisions).
   • Deletions: only pages clearly wrong or superseded; list every
     deletion in the report.
7. Git rules in ~/nix-config: run git add -N for anything new; NEVER git
   commit, NEVER push, NEVER run ./rebuild.xsh, never sudo.
8. Budget and report: keep the review tight — aim for at most ~25 tool calls;
   if you are near that, stop and report. "Nothing to save" is a real option
   but should NOT be the default. Final report: each file changed/created
   with a one-line rationale, every ai-memory page written or deleted (or
   the memory candidates when your scope excluded memory), and a reminder
   that ./rebuild.xsh is required to activate changes.
--- END REVIEWER TASK ---`;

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
