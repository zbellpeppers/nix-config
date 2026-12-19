// format-on-write — after a successful write/edit tool call, format the
// touched file in place: .nix → alejandra, .nu → nufmt, .py → ruff format.
// Best-effort: a formatter failure (missing binary, parse error, timeout)
// surfaces as a warning and never blocks or rewrites the tool result.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { extname, isAbsolute, join } from "node:path";

const FORMATTERS: Record<string, { cmd: string; args: string[] }> = {
  ".nix": { cmd: "alejandra", args: ["-q"] },
  ".nu": { cmd: "nufmt", args: [] },
  ".py": { cmd: "ruff", args: ["format", "--quiet"] },
};

const TIMEOUT_MS = 15_000;

export default function formatOnWrite(pi: ExtensionAPI) {
  pi.on("tool_result", async (event, ctx) => {
    try {
      if (event.toolName !== "write" && event.toolName !== "edit") return;
      if (event.isError) return;
      const raw = event.input.path;
      if (typeof raw !== "string" || raw === "") return;
      const path = isAbsolute(raw) ? raw : join(ctx.cwd, raw);
      const formatter = FORMATTERS[extname(path).toLowerCase()];
      if (!formatter) return;
      const result = await pi.exec(
        formatter.cmd,
        [...formatter.args, path],
        { timeout: TIMEOUT_MS, signal: ctx.signal },
      );
      if (result.code !== 0) {
        const detail = (result.stderr || result.stdout).trim().split("\n")[0];
        ctx.ui.notify(
          `format-on-write: ${formatter.cmd} failed for ${path}` +
            (detail ? `: ${detail.slice(0, 120)}` : ""),
          "warning",
        );
      }
    } catch {
      // a formatter problem must never disturb the session
    }
  });
}
