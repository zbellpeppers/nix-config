// tool-search calibration bench: runs the REAL extension (../index.ts) against
// the REAL catalog snapshot with floors disabled, so you see the full top-N
// score profile per query — including matches that would fall below the
// production floors. Use it to recalibrate PI_TS_ACTIVATE_MIN / PI_TS_WEAK_MIN
// / PI_TS_OVERRIDE_MIN after adding tools or swapping the embedder.
//
// Usage (from this directory):
//   nix shell nixpkgs#nodejs -c node bench.mjs                 # default battery
//   nix shell nixpkgs#nodejs -c node bench.mjs "my query" ...  # custom queries
//
// Prereq: a catalog snapshot at ./catalog.json — generate it with the probe:
//   pi -p -e ./probe-dump.ts "ok"        (writes ./catalog.json; see README.md)
//
// The harness copies index.ts + shared/embed.ts into a scratch dir and
// symlinks `typebox` from
// pi's bundled node_modules (ESM resolves deps relative to the importing
// file, so the repo copy can't resolve them in place). Scratch lives under
// /tmp/agents (systemd-tmpfiles sweeps >1d idle).

import { readFileSync, writeFileSync, mkdirSync, symlinkSync, cpSync, existsSync } from "node:fs";
import { execSync } from "node:child_process";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url));
const CATALOG = join(HERE, "catalog.json");

if (!existsSync(CATALOG)) {
  console.error(`Missing ${CATALOG} — generate it first: pi -p -e ${HERE}/probe-dump.ts "ok"`);
  process.exit(1);
}

// --- scratch setup: copy extension + symlink runtime deps from pi's bundle ---
const piBin = execSync("readlink -f \"$(command -v pi)\"").toString().trim();
const piModules = join(dirname(dirname(piBin)), "lib/node_modules/pi-monorepo/node_modules");
const scratch = "/tmp/agents/tool-search-bench";
mkdirSync(join(scratch, "node_modules"), { recursive: true });
cpSync(join(HERE, "..", "index.ts"), join(scratch, "index.ts"));
// index.ts imports the shared pipeline from ./embed.ts (bundled by
// extensions/default.nix) — copy it beside the scratch entry.
cpSync(join(HERE, "..", "..", "shared", "embed.ts"), join(scratch, "embed.ts"));
for (const dep of ["typebox"]) {
  const link = join(scratch, "node_modules", dep);
  if (!existsSync(link)) symlinkSync(join(piModules, dep), link);
}

// Floors off, weak gate off (0.0 boundary can never fire), weak-tag noise
// off: see the full top-10 per query.
process.env.PI_TS_ACTIVATE_MIN = "0.0";
process.env.PI_TS_WEAK_MIN = "0.0";

const mod = await import(`${scratch}/index.ts?t=${Date.now()}`);
const catalog = JSON.parse(readFileSync(CATALOG, "utf8"));

// Mock pi: direct tools + core built-ins active; activation is a no-op so the
// pools stay stable across queries within one bench run. The extension
// registers tool_search AND call_tool (Design B) — bench the search half.
let tool;
const activeSet = new Set(catalog.filter((t) => t.exposure === "direct").map((t) => t.name));
for (const b of ["read", "bash", "edit", "write", "tool_search", "codemode"]) activeSet.add(b);
mod.default({
  registerTool: (t) => { if (t.name === "tool_search") tool = t; },
  getActiveTools: () => [...activeSet],
  setActiveTools: () => {},
  getAllTools: () => catalog,
});

const DEFAULT_BATTERY = [
  // clearly relevant
  ["rebuild and apply the system configuration", "rel"],
  ["search the web for information", "rel"],
  ["find github issues about a bug", "rel"],
  ["remember something for later sessions", "rel"],
  ["run a command in the background and get notified when done", "rel"],
  ["check whether the config builds without activating", "rel"],
  ["list system generations and roll back", "rel"],
  ["what does the live config resolve an option to", "rel"],
  ["manage the opnsense router firewall", "rel"],
  // ambiguous / borderline
  ["update the package lock file", "amb"],
  ["restart a service after a config change", "amb"],
  ["check gpu usage on the local model server", "amb"],
  ["read a very large log file efficiently", "amb"],
  // garbage / irrelevant
  ["quantum calculus homework help", "junk"],
  ["best pizza in naples", "junk"],
  ["write a poem about the sea", "junk"],
];

const cli = process.argv.slice(2);
const QUERIES = cli.length > 0 ? cli.map((q) => [q, "run"]) : DEFAULT_BATTERY;

const rows = [];
for (const [query, kind] of QUERIES) {
  const r = await tool.execute("bench", { query, limit: 10 });
  const parsed = r.content[0].text
    .split("\n")
    .map((l) => l.trim().match(/^(\d\.\d+) (\S+)(.*)$/))
    .filter(Boolean)
    .map((m) => ({
      score: parseFloat(m[1]),
      name: m[2],
      kind: m[3].includes("already declared") ? "declared" : "dispatch",
    }));
  rows.push({ query, kind, results: parsed });
  if (parsed.length === 0) {
    console.log(`[${kind}] "${query}" -> NO PARSEABLE ROWS, raw response:`);
    console.log(r.content[0].text);
    continue;
  }
  const top = parsed[0];
  console.log(`[${kind}] "${query}" -> top: ${top ? top.score.toFixed(3) + " " + top.name : "NONE"} (n=${parsed.length})`);
}

console.log("\n=== FULL SCORE TABLE ===");
for (const row of rows) {
  console.log(`\n[${row.kind}] ${row.query}`);
  for (const r of row.results) {
    console.log(`  ${r.score.toFixed(3)} ${r.kind === "declared" ? "(decl)" : "(disp)"} ${r.name}`);
  }
}

// Threshold analysis: per-query top-1, grouped by kind. Recalibrate so the
// floor sits above the junk top-1 ceiling and below the lowest relevant
// correct-tool score.
const byKind = {};
for (const row of rows) {
  const top1 = row.results[0];
  (byKind[row.kind] ??= []).push(top1 ? top1.score : 0);
}
console.log("\n=== TOP-1 BY KIND ===");
for (const [kind, scores] of Object.entries(byKind)) {
  console.log(`  ${kind}: min ${Math.min(...scores).toFixed(3)}  max ${Math.max(...scores).toFixed(3)}`);
}