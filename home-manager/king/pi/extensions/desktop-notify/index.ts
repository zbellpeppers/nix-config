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
const XPROP = "/run/current-system/sw/bin/xprop";
const REPLACE_ID = 9998; // volume OSD uses 9999

type XEnv = { DISPLAY?: string; XAUTHORITY?: string };

function run(cmd: string, args: string[], env?: XEnv): Promise<string> {
  return new Promise((resolve, reject) => {
    execFile(
      cmd,
      args,
      { timeout: 5000, env: env ? { ...process.env, ...env } : process.env },
      (err, stdout) => (err ? reject(err) : resolve(stdout)),
    );
  });
}

// pi-web's service has no DISPLAY; recover it from oxwm's environ.
async function xEnv(): Promise<XEnv | null> {
  if (process.env.DISPLAY) return process.env;
  try {
    const pid = (await run("pgrep", ["-x", "oxwm"])).trim().split("\n")[0];
    const raw = await new Promise<string>((resolve, reject) => {
      execFile(
        "sh",
        ["-c", `tr '\\0' '\\n' < /proc/${pid}/environ`],
        { timeout: 5000 },
        (err, stdout) => (err ? reject(err) : resolve(stdout)),
      );
    });
    const env: XEnv = {};
    for (const line of raw.split("\n")) {
      if (line.startsWith("DISPLAY=")) env.DISPLAY = line.slice(8);
      if (line.startsWith("XAUTHORITY=")) env.XAUTHORITY = line.slice(11);
    }
    return env.DISPLAY ? env : null;
  } catch {
    return null;
  }
}

// True when the focused window is a gamescope nested window: the pointer
// is captured there, so a dunst popup would be unclickable until the
// game exits. Defer instead of dropping.
async function gamescopeFocused(): Promise<boolean> {
  const env = await xEnv();
  if (!env) return false;
  try {
    const root = await run(XPROP, ["-root", "_NET_ACTIVE_WINDOW"], env);
    const id = root.match(/0x[0-9a-f]+/i)?.[0];
    if (!id) return false;
    const cls = await run(XPROP, ["-id", id, "WM_CLASS"], env);
    return cls.includes(".gamescope-wrapped");
  } catch {
    return false;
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
      // Hold while a gamescope window has focus; send once focus leaves
      // (cap 1h, then send anyway).
      for (let i = 0; i < 720; i++) {
        if (!(await gamescopeFocused())) break;
        await new Promise((r) => setTimeout(r, 5000));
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