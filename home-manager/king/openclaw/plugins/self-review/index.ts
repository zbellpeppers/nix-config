// Session self-review for the king OpenClaw gateway — the counterpart of
// pi's self-review extension (home-manager/king/pi/extensions/self-review/index.ts).
//
// Gate: at agent_end, if enough assistant turns passed since the last fire
// for this session AND the new window shows learning signals (a user
// correction or repeated tool failures), fork the finished turn through
// api.runtime.subagent.runForkedTurn into a hidden reviewer run. The fork
// inherits the session's conversation, model, and cached prefix, and may run
// read/ls/exec; it patches/creates skills in the nix-config repo — the only
// writable skill location (the store bundle under /nix/store is read-only).
// It never commits, pushes, rebuilds, or sudoes.
//
// The fork runs pi's gate-the-spawn adapted to the fork model: a bounded
// self-assessment over the inherited context (no transcript reads) with
// three outcomes — nothing durable → stop; structural drift only → fix
// INDEX.md inline; durable lessons → full review.
//
// Cadence: no once-per-session cap; a review can only fire MIN_TURNS_BETWEEN
// _REVIEWS assistant turns after the previous one, so long sessions get
// reviewed repeatedly. Unlike the pi version, the fork sees the whole
// session context (no transcript-line offset); the watermark only paces
// reviews, and the reviewer prompt scopes extraction to durable lessons.
//
// Watermarks persist to a small JSON file (runtime state, not config), so a
// gateway restart does not reset cadence.

import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { homedir } from "node:os";

const MIN_TURNS_BETWEEN_REVIEWS = 15; // hard interval since the last fire
const MIN_FIRST_ASSISTANT_TURNS = 8; // first fire needs a real session
const MIN_USER_MESSAGES = 2; // skip single-shot sessions (first fire only)
const MIN_FAILED_TOOLS = 3; // repeated friction in the window
const MAX_TRACKED_SESSIONS = 200; // prune stale state
const WATERMARK_MAX_AGE_MS = 7 * 24 * 60 * 60 * 1000; // drop watermarks older than a week
const FORK_TIMEOUT_MS = 600_000; // reviewer budget: ~25 tool calls on local vllm
const WATERMARK_FILE = join(homedir(), ".openclaw", "self-review-watermarks.json");
// Sessions that must never review themselves: subagents, cron, heartbeat,
// incognito, and ACP runs (keys carry these as a segment).
const NON_INTERACTIVE = /(^|:)(subagent|cron|heartbeat|incognito|acp)(:|$)/i;
const CORRECTION =
  /\b(remember this|don'?t (?:do|use|run)|stop doing|that'?s (?:wrong|not)|no,? (?:that|use|it)|actually,? (?:it|we|use|the)|correct(ed)? (?:me|us|the|this))\b/i;

interface SessionState {
  assistantTurns: number; // assistant turns at the last fire
  userMessages: number; // user prompts at the last fire
  failedTools: number; // tool errors at the last fire
  corrections: number; // correction-flagged prompts at the last fire
  ts: number; // epoch ms of the last fire (for watermark pruning)
}

// Live cumulative counters, in-memory only (a restart re-counts the current
// session's window; the persisted watermark keeps cadence correct).
interface Counters {
  assistantTurns: number;
  userMessages: number;
  failedTools: number;
  corrections: number;
}

function emptyCounters(): Counters {
  return { assistantTurns: 0, userMessages: 0, failedTools: 0, corrections: 0 };
}

function loadWatermarks(): Map<string, SessionState> {
  try {
    const raw = JSON.parse(readFileSync(WATERMARK_FILE, "utf8")) as Record<
      string,
      SessionState
    >;
    return new Map(Object.entries(raw));
  } catch {
    return new Map(); // missing/corrupt file = no history
  }
}

function saveWatermarks(map: Map<string, SessionState>): void {
  try {
    const now = Date.now();
    for (const [key, state] of map) {
      if (now - state.ts > WATERMARK_MAX_AGE_MS) map.delete(key);
    }
    if (map.size > MAX_TRACKED_SESSIONS) {
      // Keep the most recent MAX_TRACKED_SESSIONS watermarks.
      const sorted = [...map.entries()].sort((a, b) => b[1].ts - a[1].ts);
      for (const [key] of sorted.slice(MAX_TRACKED_SESSIONS)) map.delete(key);
    }
    mkdirSync(dirname(WATERMARK_FILE), { recursive: true });
    writeFileSync(
      WATERMARK_FILE,
      JSON.stringify(Object.fromEntries(map), null, 1) + "\n",
    );
  } catch {
    // Persistence is best-effort; a failed write only loses cadence memory.
  }
}

function textOf(value: unknown): string {
  if (typeof value === "string") return value;
  if (Array.isArray(value)) return value.map(textOf).join(" ");
  if (value && typeof value === "object" && "text" in value)
    return textOf((value as { text: unknown }).text);
  return "";
}

function sessionKeyOf(event: any, ctx: any): string | undefined {
  const key =
    ctx?.sessionKey ?? ctx?.sessionId ?? event?.sessionKey ?? event?.sessionId;
  return typeof key === "string" && key.length > 0 ? key : undefined;
}

const REVIEWER_TASK = `You are the self-review agent for this OpenClaw installation (king). The conversation above is the evidence; the watermark pacing means an earlier review may already have covered older parts — extract only what is durable NOW. If an earlier self-review fork's report is visible in the inherited context, everything it covered is already reviewed — never re-extract from it.

0. FIRST read the repo-conventions skill in full and follow it for everything below:
   ~/nix-config/home-manager/king/openclaw/skills/nix/nix-config/SKILL.md
   (INDEX.md rule, git/commit rules, eval smoke test.)

1. GATE — bounded self-assessment; no file edits yet. The conversation is
   already in your context: skim it for what this window produced —
   corrections, friction, discoveries, and any files added/moved/renamed/
   deleted anywhere in the config. At most 2 tool calls for the assessment
   itself, no transcript reads. Check durability against the ai-memory
   briefing injected at session start (recently updated pages) and the
   current SKILL.md files.

2. ROUTE on what the assessment found:
   • Nothing durable, or everything already captured in memory or the
     skills → stop: reply with one line ("self-review: nothing new") and
     do nothing else.
   • Structural file drift but no skill-worthy lessons → fix INDEX.md
     yourself, inline: compare git status/diff against the entries and add
     or adjust the one-line-per-entry lines to match. No further steps.
   • Something durable AND not already captured → run the full review below.

3. Extract only durable, reusable lessons: procedures that took trial and error, corrections the user gave, tool or environment quirks, recurring pitfalls. Do NOT capture (these become persistent self-imposed constraints that bite later when the environment changes):
   • Environment-dependent failures (missing binaries, "command not found", unconfigured credentials, fresh-install errors) — capture the FIX, never "X does not work".
   • Negative claims about tools or features — they harden into refusals cited against yourself for months after the problem was fixed.
   • Transient errors that resolved before the session ended; if a retry worked, the lesson is the retry pattern, not the failure.
   • One-off task narratives — a specific removal/migration/decision is not a class of work that warrants a skill.
   • Unresolved failures: if no working method was found, do NOT write the attempts up as guidance. Say "Nothing to save", or capture ONLY an independently verified alternative — never the dead ends.
4. Route each lesson to EXACTLY ONE place (never both — duplication is how a memory page ends up restating a SKILL.md until both hit their limits):
   • "How to do this class of task" → a skill (step 5).
   • Durable facts about the user, this machine, or current operational state → ai-memory. You cannot write memory: list memory candidates in your final report instead.
5. Skill updates — preference ladder, earliest fit wins:
   1. Patch a skill that was loaded or consulted during the conversation.
   2. Patch an existing umbrella skill. Skills live in the nix-config repo at ~/nix-config/home-manager/king/openclaw/skills/<category>/<name>/SKILL.md (categories: code, home-devices, nix, openclaw, radiance-fleet). The running gateway loads a read-only nix-store bundle rebuilt from that tree — never write under /nix/store. List the existing skill directories and their descriptions first.
   3. Never create per-session or per-incident skills/support files. A new skill name MUST be class-level — not an error string, codename, or "fix-X-today" artifact. If the name only makes sense for today's task, it is wrong: fall back to 1 or 2.
   Read-before-write: read a SKILL.md in full before patching it; content quoted from the conversation does not count. NEVER delete a skill during a review — note overlaps in your report instead (consolidation is a separate pass).
6. INDEX.md maintenance: ~/nix-config/INDEX.md is the one-line-per-entry repo map. If this window added, removed, moved, or renamed ANY FILES in the config — or your step-5 changes alter the map — update only the affected entries, keeping the one-line-per-entry format. If nothing structural changed, leave it alone.
7. Git rules in ~/nix-config: run git add -N for anything new; NEVER git commit, NEVER push, NEVER run ./rebuild.nu, never sudo.
8. Budget and report: keep the review tight — aim for at most ~25 tool calls; if you are near that, stop and report. "Nothing to save" is a real option but should NOT be the default. Final report: each file changed/created with a one-line rationale, the ai-memory candidates, and a reminder that ./rebuild.nu is required to activate changes.`;

export default function register(api: any) {
  const lastReview = loadWatermarks();
  const counters = new Map<string, Counters>();

  function bump(key: string, field: "userMessages" | "failedTools" | "corrections", amount = 1): Counters {
    let c = counters.get(key);
    if (!c) {
      c = emptyCounters();
      counters.set(key, c);
    }
    c[field] += amount;
    return c;
  }

  api.on("before_prompt_build", (event: any, ctx: any) => {
    try {
      const key = sessionKeyOf(event, ctx);
      if (!key || NON_INTERACTIVE.test(key)) return;
      const prompt = textOf(
        event?.prompt ?? event?.userPrompt ?? event?.message ??
          event?.messages?.at?.(-1),
      );
      if (prompt.trim().length === 0) return;
      const c = bump(key, "userMessages");
      if (CORRECTION.test(prompt)) bump(key, "corrections");
    } catch {
      // A broken gate must never disturb the session.
    }
  });

  api.on("after_tool_call", (event: any, ctx: any) => {
    try {
      const key = sessionKeyOf(event, ctx);
      if (!key || NON_INTERACTIVE.test(key) || !event?.error) return;
      bump(key, "failedTools");
    } catch {
      // A broken gate must never disturb the session.
    }
  });

  api.on("agent_end", (event: any, ctx: any) => {
    try {
      const key = sessionKeyOf(event, ctx);
      if (!key || NON_INTERACTIVE.test(key)) return;
      const c = bump(key, "assistantTurns");

      const prev = lastReview.get(key);
      const since = c.assistantTurns - (prev?.assistantTurns ?? 0);
      // Hard turn interval since the last fire (first fire: since start).
      if (since < MIN_TURNS_BETWEEN_REVIEWS) return;
      // First fire needs a real session.
      const firstFireShort =
        !prev &&
        (c.assistantTurns < MIN_FIRST_ASSISTANT_TURNS ||
          c.userMessages < MIN_USER_MESSAGES);

      // Learning signals, counted only over the window since the last fire —
      // old friction must not re-trigger a review.
      const failed = c.failedTools - (prev?.failedTools ?? 0);
      const corrections = c.corrections - (prev?.corrections ?? 0);
      const signalsShort = !(corrections > 0 || failed >= MIN_FAILED_TOOLS);
      // One line per review-decision point (hard interval met at most), so
      // gate near-misses are visible on the same gateway-log surface as the
      // fire lines; silence below this point means the interval wasn't met.
      console.log(
        `[self-review] gate ${JSON.stringify({ session: key, since, assistantTurns: c.assistantTurns, userMessages: c.userMessages, corrections, failed, decision: firstFireShort ? "skip:first-fire" : signalsShort ? "skip:signals" : "fire" })}`,
      );
      if (firstFireShort || signalsShort) return;

      // Fire: record the watermark for the next interval (persisted), then
      // fork the finished turn. Deliberately not awaited — agent_end has a
      // short hook budget and the foreground reply must never wait; the fork
      // runs detached and forks of this plugin serialize one at a time.
      lastReview.set(key, {
        assistantTurns: c.assistantTurns,
        userMessages: c.userMessages,
        failedTools: c.failedTools,
        corrections: c.corrections,
        ts: Date.now(),
      });
      saveWatermarks(lastReview);

      const runtime = api?.runtime;
      const subagent = runtime?.subagent;
      if (!subagent || typeof subagent.runForkedTurn !== "function") {
        console.warn("[self-review] runtime.subagent.runForkedTurn unavailable — review skipped");
        return;
      }
      const through =
        ctx?.completedTurn?.sessionId && ctx?.completedTurn?.entryId
          ? {
              sessionId: ctx.completedTurn.sessionId,
              entryId: ctx.completedTurn.entryId,
            }
          : undefined;
      const call = subagent.runForkedTurn({
        sessionKey: ctx?.sessionKey ?? key,
        ...(through ? { through } : {}),
        prompt: REVIEWER_TASK,
        tools: ["read", "ls", "exec"],
        runId: `self-review:${key}:${Date.now()}`,
        timeoutMs: FORK_TIMEOUT_MS,
      });
      Promise.resolve(call)
        .then((result: any) => {
          if (result?.status === "refused")
            console.warn(`[self-review] fork refused: ${result?.reason}`);
          else if (result?.status === "settled")
            console.log(`[self-review] review settled: ${key}`);
          else console.warn(`[self-review] fork outcome: ${JSON.stringify(result)}`);
        })
        .catch((err: unknown) => {
          console.warn(`[self-review] fork failed: ${String(err)}`);
        });
    } catch {
      // A broken gate must never disturb the session.
    }
  });
}
