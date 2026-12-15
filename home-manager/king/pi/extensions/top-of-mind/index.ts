// top-of-mind — goose-TOM-style standing reminder, injected once per user
// message (user-approved 2026-12-15 variant: append-to-each-message instead
// of goose's every-turn working-memory injection — tail append keeps the
// provider prefix cache intact).
//
// before_agent_start (messageType "user" only) appends a persistent custom
// message with the merged standing instructions, in order:
//   1. global  ~/.pi/agent/top-of-mind.md (nix-managed store symlink)
//   2. local   .pi/top-of-mind.md walked up from ctx.cwd, root-first
//              (deepest/most-specific last, closest to the user's message)
//   3. env     PI_TOP_OF_MIND literal, last (mutable escape hatch)
// Each source capped at 64 KB (UTF-8-safe truncation, goose parity).
// Re-read every run: file edits take effect on the next message, no rebuild.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { readFileSync, existsSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join, resolve } from "node:path";

const CAP = 64 * 1024;
const GLOBAL_FILE = join(homedir(), ".pi", "agent", "top-of-mind.md");
const LOCAL_REL = join(".pi", "top-of-mind.md");

function capUtf8(text: string): string {
  const buf = Buffer.from(text, "utf8");
  if (buf.byteLength <= CAP) return text;
  // cut at the byte cap, drop a trailing partial-char replacement run
  return Buffer.from(buf.subarray(0, CAP))
    .toString("utf8")
    .replace(/\uFFFD+$/, "")
    .trimEnd();
}

function readSource(path: string): string | undefined {
  try {
    if (!existsSync(path)) return undefined;
    const text = readFileSync(path, "utf8").trim();
    return text ? capUtf8(text) : undefined;
  } catch {
    return undefined;
  }
}

function localSources(cwd: string): string[] {
  const found: string[] = [];
  let dir = resolve(cwd);
  for (;;) {
    const candidate = join(dir, LOCAL_REL);
    if (existsSync(candidate)) found.push(candidate);
    const parent = dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }
  return found.reverse(); // root-first, cwd last = most specific last
}

export default function topOfMindExtension(pi: ExtensionAPI) {
  pi.on("before_agent_start", async (event, ctx) => {
    try {
      if (event.messageType !== "user") return;
      const parts: string[] = [];
      const global = readSource(GLOBAL_FILE);
      if (global) parts.push(global);
      for (const path of localSources(ctx.cwd)) {
        const content = readSource(path);
        if (content) parts.push(content);
      }
      const env = process.env.PI_TOP_OF_MIND?.trim();
      if (env) parts.push(capUtf8(env));
      if (parts.length === 0) return;
      return {
        message: {
          customType: "top-of-mind",
          content: "<top-of-mind>\n" + parts.join("\n\n") + "\n</top-of-mind>",
          display: false,
        },
      };
    } catch {
      // a broken reminder must never disturb the session
      return undefined;
    }
  });
}