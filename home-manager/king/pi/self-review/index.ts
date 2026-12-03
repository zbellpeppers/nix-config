import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Self-review nudge: at the end of a run, if enough turns have passed
// since the LAST self-review for this session AND the new window shows
// learning signals (user corrections or repeated tool failures), inject a
// continuation asking the agent to spawn a review subagent. The subagent
// reads only the transcript since the last review and patches/creates
// skills in the nix-config repo (the only writable location —
// ~/.agents/skills is a read-only nix-store symlink farm).
//
// Cadence: no once-per-session cap. A review can only fire
// MIN_TURNS_BETWEEN_REVIEWS assistant turns after the previous one (the
// first one after session start), so long sessions that span several
// compactions get reviewed repeatedly, each pass scoped to the new
// context only.
//
// State is kept per session file (a pi-web process serves many sessions)
// and is process-local: a pi restart simply resets the cadence.

const MIN_TURNS_BETWEEN_REVIEWS = 8; // hard interval since the last fire
const MIN_FIRST_ASSISTANT_TURNS = 8; // first fire needs a real session
const MIN_USER_MESSAGES = 2; // skip single-shot sessions (first fire only)
const MIN_FAILED_TOOLS = 3; // repeated friction in the window
const MAX_TRACKED_SESSIONS = 100; // prune stale state in long-lived processes
const CORRECTION =
  /\b(remember this|don'?t (?:do|use|run)|stop doing|that'?s (?:wrong|not)|no,? (?:that|use|it)|actually,? (?:it|we|use|the)|correct(ed)? (?:me|us|the|this))\b/i;

interface SessionState {
  assistantTurns: number; // assistant turns at the last fire
  entryCount: number; // branch entries at the last fire (transcript line)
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
  const lastReview = new Map<string, SessionState>();

  pi.on("agent_before_settle", async (event, ctx) => {
    try {
      if (typeof ctx.isSubagentInfo === "function" && ctx.isSubagentInfo()) return;

      const branch = ctx.sessionManager.getBranch();
      const sessionFile = ctx.sessionManager.getSessionFile() ?? "(in-memory session)";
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
      if (inWindow < MIN_TURNS_BETWEEN_REVIEWS) return;
      if (!prev && (assistant < MIN_FIRST_ASSISTANT_TURNS || user < MIN_USER_MESSAGES)) return;

      // Learning signals, counted only over the window since the last
      // fire — old friction must not re-trigger a review.
      const windowStart = prev?.entryCount ?? 0;
      let failed = 0;
      let correction = false;
      for (let i = windowStart; i < branch.length; i++) {
        const entry = branch[i];
        if (entry.type !== "message") continue;
        const m = entry.message;
        if (m.role === "user" && CORRECTION.test(textOf(m.content))) correction = true;
        else if (m.role === "toolResult" && m.isError) failed++;
      }
      if (!(correction || failed >= MIN_FAILED_TOOLS)) return;

      // Fire: record the watermark for the next interval.
      if (lastReview.size >= MAX_TRACKED_SESSIONS) lastReview.clear();
      lastReview.set(key, { assistantTurns: assistant, entryCount: branch.length });

      const firstLine = windowStart + 1; // 1-based file line of the window start

      const nudge = `Self-review nudge (periodic).
Spawn ONE subagent with agent 'delegate' (the lightweight builtin that inherits the parent model; there is no 'default' agent) and label "session self-review", with the exact task below, then tell the user in one line that it was dispatched and stop — do not do the review yourself.

--- REVIEWER TASK ---
You are a self-review agent for this pi installation.
0. FIRST, read these two skills in full and follow them for everything below:
   - ~/nix-config/home-manager/king/pi/skills/pi/pi-config/SKILL.md
   - ~/nix-config/home-manager/king/pi/skills/pi/create-skills/SKILL.md
1. Read the session transcript at ${sessionFile} (JSON lines; roles: user / assistant / toolResult).
   START AT LINE ${firstLine} of the file — everything before it was already
   reviewed by an earlier self-review. Consider ONLY content from that line
   onward; do not re-extract lessons from the earlier part.
2. Extract only durable, reusable lessons from that window: procedures that took trial and error, corrections the user gave, tool or environment quirks, recurring pitfalls. Skip one-off task details, code snippets, and session outcomes.
3. Skills live in the nix-config repo at ~/nix-config/home-manager/king/pi/skills/<category>/<name>/SKILL.md (per the pi-config skill; some skills are flat at skills/<name>/).
   - ~/.agents/skills/ is READ-ONLY (nix-store symlinks): never write there.
   - List the existing skill directories and their SKILL.md descriptions first.
   - Prefer patching an existing skill. Create a new skill only when nothing existing covers the pattern AND it is clearly reusable across sessions.
   - New skills: follow the create-skills skill (directory + SKILL.md frontmatter, description carrying the trigger signals).
4. Git rules in ~/nix-config: run \`git add -N <new files>\` for anything new; NEVER git commit, NEVER push, NEVER run ./rebuild.xsh, never sudo.
5. Final report: each file changed/created with a one-line rationale, and a reminder that \`./rebuild.xsh\` is required to activate changes.
--- END REVIEWER TASK ---`;

      return {
        entries: [
          ...event.entries,
          {
            type: "custom_message",
            customType: "self-review-nudge",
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
