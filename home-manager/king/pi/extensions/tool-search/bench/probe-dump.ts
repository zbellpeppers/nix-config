// probe-dump — throwaway extension that writes the live tool catalog
// (name/label/description/exposure) to ./catalog.json for bench.mjs.
//
// Run: pi -p -e ./probe-dump.ts "ok"
//
// MCP servers register asynchronously, so it waits until the tool count is
// stable (6 consecutive 500ms polls with no change) before dumping — breaking
// on the first mcp__ tool races the slower servers (observed: 99 of ~189
// tools with a first-match break). Caveat: a plain `pi -p` run also loads
// every configured extension from settings.json, so side-effectful ones fire
// against the throwaway session — harmless for a dump, but don't point this
// at a session you care about.
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

export default function (pi: ExtensionAPI) {
  pi.on("before_agent_start", async () => {
    let last = -1;
    let stable = 0;
    for (let i = 0; i < 60 && stable < 6; i++) {
      const n = pi.getAllTools().length;
      stable = n === last ? stable + 1 : 0;
      last = n;
      await sleep(500);
    }
    const dump = pi.getAllTools().map((t: any) => ({
      name: String(t.name),
      label: t.label ?? "",
      description: t.description ?? "",
      exposure: t.exposure ?? "",
    }));
    const out = join(dirname(fileURLToPath(import.meta.url)), "catalog.json");
    writeFileSync(out, JSON.stringify(dump, null, 1));
    console.error(`probe-dump: wrote ${dump.length} tools to ${out}`);
  });
}