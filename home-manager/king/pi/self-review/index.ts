import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Self-review nudge: at the end of a long session that shows learning
// signals (user corrections or repeated tool failures), inject one
// continuation asking the agent to spawn a review subagent. The
// subagent reads the transcript and patches/creates skills in the
// nix-config repo (the only writable location — ~/.agents/skills is a
// read-only nix-store symlink farm).
//
// Thresholds are deliberately conservative: one nudge per session,
// long runs only, and the gate fires on at most one extra provider
// request per session.

const MIN_ASSISTANT_TURNS = 8; // long enough to have learned something
const MIN_USER_MESSAGES = 2; // skip single-shot sessions
const MIN_FAILED_TOOLS = 3; // repeated friction in a run
const CORRECTION =
  /\b(remember this|don'?t (?:do|use|run)|stop doing|that'?s (?:wrong|not)|no,? (?:that|use|it)|actually,? (?:it|we|use|the)|correct(ed)? (?:me|us|the|this))\b/i;

function textOf(content: unknown): string {
  if (typeof content === "string") return content;
  if (Array.isArray(content))
    return content
      .map((b) => (b && typeof b === "object" && "text" in b ? String((b as { text: unknown }).text) : ""))
      .join(" ");
  return "";
}

export default function (pi: ExtensionAPI) {
  let nudged = false; // once per session

  pi.on("agent_before_settle", async (event, ctx) => {
    if (nudged) return;
    try {
      if (typeof ctx.isSubagentInfo === "function" && ctx.isSubagentInfo()) return;

      let assistant = 0;
      let user = 0;
      let failed = 0;
      let correction = false;

      for (const entry of ctx.sessionManager.getBranch()) {
        if (entry.type !== "message") continue;
        const m = entry.message;
        if (m.role === "assistant") {
          assistant++;
        } else if (m.role === "user") {
          user++;
          if (CORRECTION.test(textOf(m.content))) correction = true;
        } else if (m.role === "toolResult" && m.isError) {
          failed++;
        }
      }

      const longEnough = assistant >= MIN_ASSISTANT_TURNS && user >= MIN_USER_MESSAGES;
      if (!longEnough || !(correction || failed >= MIN_FAILED_TOOLS)) return;

      nudged = true;
      const sessionFile = ctx.sessionManager.getSessionFile() ?? "(in-memory session)";

      const nudge = `Self-review nudge (end of session).
Spawn ONE subagent with agent `delegate` (the lightweight builtin that inherits the parent model; there is no `default` agent) and label "session self-review", with the exact task below, then tell the user in one line that it was dispatched and stop — do not do the review yourself.

--- REVIEWER TASK ---
You are a self-review agent for this pi installation.
0. FIRST, read these two skills in full and follow them for everything below:
   - ~/nix-config/home-manager/king/pi/skills/pi/pi-config/SKILL.md
   - ~/nix-config/home-manager/king/pi/skills/pi/create-skills/SKILL.md
1. Read the session transcript at ${sessionFile} (JSON lines; roles: user / assistant / toolResult).
2. Extract only durable, reusable lessons: procedures that took trial and error, corrections the user gave, tool or environment quirks, recurring pitfalls. Skip one-off task details, code snippets, and session outcomes.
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
