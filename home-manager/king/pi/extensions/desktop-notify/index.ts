import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { execFile } from "node:child_process";

// Desktop notification when a pi run fully settles (agent_settled: no
// automatic retry/compaction/queued continuation will run). pi-web's
// systemd user service carries DBUS_SESSION_BUS_ADDRESS, so dunstify
// reaches the X11-session dunst over the session bus — no DISPLAY
// needed. dunstify is the only notification CLI installed (no
// notify-send); absolute path because the volume-osd lesson applies:
// spawn contexts may lack a usable PATH. Same daemon/config as the
// volume OSD, so popups are uniform. Best-effort: never disturb the
// session.

const DUNSTIFY = "/etc/profiles/per-user/zachary/bin/dunstify";
const REPLACE_ID = 9998; // volume OSD uses 9999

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

export default function (pi: ExtensionAPI): void {
  pi.on("agent_settled", async (event, ctx) => {
    try {
      if (event.aborted) return;
      // Subagent/child runs (delegate/fusion) settle too — don't spam.
      if (
        process.env.PI_BG_DELEGATE_TASK_ID ||
        process.env.PI_FUSION_SOURCE_POLICY_PATH
      )
        return;
      let body = "Agent finished.";
      const branch = ctx.sessionManager.getBranch();
      for (let i = branch.length - 1; i >= 0; i--) {
        const e = branch[i] as {
          type?: string;
          message?: { role?: string; content?: unknown };
        };
        if (e.type !== "message" || e.message?.role !== "assistant") continue;
        const text = textOf(e.message.content).trim();
        if (text) {
          body = text.split("\n")[0].slice(0, 140);
          break;
        }
      }
      await new Promise<void>((resolve) => {
        execFile(
          DUNSTIFY,
          ["-u", "normal", "-t", "6000", "-r", String(REPLACE_ID), "pi — task complete", body],
          { timeout: 5000 },
          () => resolve(),
        );
      });
    } catch {
      // silent by design
    }
  });
}