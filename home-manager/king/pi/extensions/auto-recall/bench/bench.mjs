// auto-recall end-to-end bench: runs the REAL extension (../index.ts)
// against the REAL tool catalog (tool-search's catalog.json) + the real
// skill catalog (loadSkills for the repo cwd), floors disabled, so you see
// the full top-10 score profile per query for BOTH ranked halves.
// Scoring variants (bonus/blend/lexical) live in the shared bench
// (../shared/bench/bench.mjs) — this harness only recalibrates the
// PI_AR_* bands against the shipped embed.ts formula.
//
// Usage (from this directory):
//   node bench.mjs                    # default battery
//   node bench.mjs "my query" ...     # custom queries (tool kind: rel)
//
// Prereqs: tool-search's catalog.json (pi -p -e ../tool-search/bench/probe-dump.ts
// "ok" in that bench dir). The memory half is pointed at a dead URL (fast
// refuse) so the bench never hits ai-memory. Scratch copies live under
// /tmp/agents (tmpfiles-swept >1d idle).

import { readFileSync, mkdirSync, cpSync } from "node:fs";
import { execSync } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url));
const CATALOG = join(HERE, "..", "..", "tool-search", "bench", "catalog.json");
// Resolve loadSkills through the installed pi binary instead of a
// hardcoded store path (the old 0.22.2 pin went stale on every pi bump).
const PI_PKG = execSync("readlink -f \"$(command -v pi)\"").toString().trim();
// pi-monorepo root IS the pi-coding-agent package (dist/ at its root).
const PI_DIST = join(dirname(dirname(PI_PKG)), "lib/node_modules/pi-monorepo/dist/index.js");

try {
  readFileSync(CATALOG);
} catch {
  console.error(`Missing ${CATALOG} — regenerate it (see header).`);
  process.exit(1);
}

// Floors off, activation off (1.1 unreachable), top-10 per half, memory dead.
process.env.PI_AR_MIDDLE_MIN = "0";
process.env.PI_AR_SKILL_MIN = "0";
process.env.PI_AR_STRONG_MIN = "1.1";
process.env.PI_AR_TOP_K = "10";
process.env.PI_AR_TIMEOUT_MS = "20000";
process.env.PI_AR_MEMORY_URL = "http://127.0.0.1:1/mcp";

const scratch = "/tmp/agents/auto-recall-bench";
mkdirSync(scratch, { recursive: true });
// index.ts imports the shared pipeline from ./embed.ts — copy both.
cpSync(join(HERE, "..", "index.ts"), join(scratch, "index.ts"));
cpSync(join(HERE, "..", "..", "shared", "embed.ts"), join(scratch, "embed.ts"));
const entry = join(scratch, "index.ts");

const mod = await import(`${entry}?t=${Date.now()}`);
const catalog = JSON.parse(readFileSync(CATALOG, "utf8"));
const { loadSkills } = await import(PI_DIST);
const { skills } = loadSkills({
  cwd: join(HERE, "..", "..", "..", "..", "..", ".."), // repo root (project-scope skills are cwd-keyed)
  agentDir: `${process.env.HOME}/.pi/agent`,
  skillPaths: [],
  includeDefaults: true,
});

let tool, activated = [];
const activeSet = new Set(
  catalog.filter((t) => t.exposure === "direct").map((t) => t.name),
);
for (const b of ["read", "bash", "edit", "write", "tool_search", "codemode"])
  activeSet.add(b);
mod.default({
  registerTool: (t) => { tool = t; },
  getActiveTools: () => [...activeSet],
  setActiveTools: (names) => { activated = names.filter((n) => !activeSet.has(n)); },
  getAllTools: () => catalog,
  on: (_ev, fn) => { tool = fn; },
});

// [query, toolKind, skillKind] — kinds: rel | amb | junk, per half.
const DEFAULT_BATTERY = [
  ["rebuild and apply the system configuration", "rel", "rel"],
  ["search the web for information", "rel", "junk"],
  ["find github issues about a bug", "rel", "junk"],
  ["remember something for later sessions", "rel", "rel"],
  ["run a command in the background and get notified when done", "rel", "junk"],
  ["check whether the config builds without activating", "rel", "rel"],
  ["list system generations and roll back", "rel", "rel"],
  ["what does the live config resolve an option to", "rel", "rel"],
  ["manage the opnsense router firewall", "rel", "rel"],
  ["update the package lock file", "amb", "rel"],
  ["restart a service after a config change", "amb", "amb"],
  ["check gpu usage on the local model server", "amb", "junk"],
  ["read a very large log file efficiently", "amb", "junk"],
  ["write a nushell script to parse configuration", "junk", "rel"],
  ["shape a rough feature design before building", "junk", "rel"],
  ["is this open source project still maintained", "junk", "amb"],
  ["quantum calculus homework help", "junk", "junk"],
  ["best pizza in naples", "junk", "junk"],
  ["write a poem about the sea", "junk", "junk"],
];

const cli = process.argv.slice(2);
const QUERIES = cli.length > 0
  ? cli.map((q) => [q, "run", "run"])
  : DEFAULT_BATTERY;

const parse = (content) => {
  const tools = [], skillsFound = [];
  let half = null;
  for (const line of content.split("\n")) {
    if (/^relevant tools:/.test(line)) { half = "t"; continue; }
    if (/^relevant skills/.test(line)) { half = "s"; continue; }
    const tm = line.match(/^- (mcp__\S+) \((\d\.\d\d)\)/);
    const sm = line.match(/^- (\S+) \((\d\.\d\d)\) — read/);
    if (tm && half === "t") tools.push({ name: tm[1], score: parseFloat(tm[2]) });
    if (sm && half === "s") skillsFound.push({ name: sm[1], score: parseFloat(sm[2]) });
  }
  return { tools, skillsFound };
};

const rows = [];
for (const [query, tKind, sKind] of QUERIES) {
  activated = [];
  const out = await tool({
    messageType: "user",
    prompt: query,
    systemPromptOptions: { skills },
  });
  if (!out) {
    console.log(`[t:${tKind} s:${sKind}] "${query}" -> NO INJECTION`);
    continue;
  }
  const { tools, skillsFound } = parse(out.message.content);
  rows.push({ query, tKind, sKind, tools, skillsFound, activated: [...activated] });
  console.log(
    `[t:${tKind} s:${sKind}] "${query}" -> tool top: ${tools[0] ? tools[0].score.toFixed(3) + " " + tools[0].name : "NONE"}` +
    ` | skill top: ${skillsFound[0] ? skillsFound[0].score.toFixed(3) + " " + skillsFound[0].name : "NONE"}` +
    (activated.length ? ` | would activate: ${activated.join(",")}` : ""),
  );
}

console.log("\n=== FULL SCORE TABLE ===");
for (const r of rows) {
  console.log(`\n[t:${r.tKind} s:${r.sKind}] ${r.query}`);
  for (const t of r.tools.slice(0, 5)) console.log(`  T ${t.score.toFixed(3)} ${t.name}`);
  for (const s of r.skillsFound.slice(0, 5)) console.log(`  S ${s.score.toFixed(3)} ${s.name}`);
}

const stats = (vals) =>
  vals.length ? `min ${Math.min(...vals).toFixed(3)}  max ${Math.max(...vals).toFixed(3)}` : "none";
const byKind = (half, kindField) => {
  const out = {};
  for (const r of rows) {
    const top = r[half][0];
    (out[r[kindField]] ??= []).push(top ? top.score : 0);
  }
  for (const [k, v] of Object.entries(out)) console.log(`  ${k}: ${stats(v)}`);
};
console.log("\n=== TOP-1 BY KIND: TOOLS ===");
byKind("tools", "tKind");
console.log("=== TOP-1 BY KIND: SKILLS ===");
byKind("skillsFound", "sKind");
