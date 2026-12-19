// skill-scope — per-cwd skill prompt pruning (route B).
//
// before_agent_start mutates event.systemPromptOptions.skills (a fresh
// per-run copy — no base leakage): a skill stays in the prompt only when
// scopes.nix marks it direct AND its scope covers the session cwd.
// Deferred skills leave the prompt but stay in the catalog: the static
// skills INDEX.md (programs.pi-coding-agent.context) maps them, skill_search
// ranks them, /skill:name expands them — all read the full catalog.
//
// Mapping: scopes.json rendered from skills/scopes.nix beside this file
// (runCommand bundle in extensions/default.nix). Unmapped skills are kept
// (fail-open); a missing/unparseable mapping is a silent no-op.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

type ScopeEntry = { scope: string; direct: boolean; blurb: string };
type Mapping = Record<string, Record<string, ScopeEntry>>;

// The mapping is store-rendered and immutable for the process lifetime;
// parse once, not on every before_agent_start.
let cachedMapping: Mapping | null | undefined;
function loadMapping(): Mapping | null {
  if (cachedMapping !== undefined) return cachedMapping;
  try {
    const path = join(dirname(fileURLToPath(import.meta.url)), "scopes.json");
    cachedMapping = JSON.parse(readFileSync(path, "utf-8")) as Mapping;
  } catch {
    cachedMapping = null;
  }
  return cachedMapping;
}

function coversScope(scope: string, cwd: string): boolean {
  if (scope === "universal" || scope === "machine") return true;
  if (scope.startsWith("project:")) {
    const root = scope.slice("project:".length);
    return cwd === root || cwd.startsWith(`${root}/`);
  }
  return false;
}

export default function (pi: ExtensionAPI) {
  pi.on("before_agent_start", async (event) => {
    try {
      const mapping = loadMapping();
      if (!mapping) return;
      const cwd: string = event.systemPromptOptions?.cwd ?? "";
      event.systemPromptOptions.skills = event.systemPromptOptions.skills.filter(
        (skill: { filePath?: string }) => {
          const match = /\/skills\/([^/]+)\/([^/]+)\/SKILL\.md$/.exec(
            skill.filePath ?? "",
          );
          if (!match) return true;
          const entry = mapping[match[1]]?.[match[2]];
          if (!entry) return true;
          return entry.direct === true && coversScope(entry.scope, cwd);
        },
      );
    } catch {
      // A broken scope gate must never disturb the session.
    }
  });
}
