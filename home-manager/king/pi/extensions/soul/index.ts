// soul — injects soul.md (sitting next to this file in the store copy) into
// the system prompt verbatim, no wrapper prose. Replaces the pi-soul npm
// package, whose only extra contribution was a fixed preamble.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const SOUL_FILE = join(
  dirname(fileURLToPath(import.meta.url)),
  "soul.md",
);

export default function soulExtension(pi: ExtensionAPI) {
  pi.on("before_agent_start", async (event) => {
    try {
      const content = readFileSync(SOUL_FILE, "utf8").trim();
      if (content) event.systemPromptOptions.sections.soul = content;
    } catch {
      // a missing soul must never disturb the session
    }
  });
}