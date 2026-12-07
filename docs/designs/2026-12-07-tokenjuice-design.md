# tokenjuice: module + declarative pi wiring (2026-12-07)

## Intent

Reintroduce tokenjuice (vincentkoc/tokenjuice) for lean output compaction of
noisy bash results in pi — after removing pi-rtk-rewrite the same day for
rewriting mission-critical commands. tokenjuice's key difference: it stores
the raw bytes of every rewrite (`~/.tokenjuice/artifacts`) so any compacted
output is recoverable via `tokenjuice cat <artifact-id>`, and `/tj raw-next`
bypasses compaction for one command.

## Decisions

- **Default ON** (user choice 2026-12-07). No `skipCommandNames` initially;
  artifact recovery + `/tj raw-next` are the safety valves. Add a skip list
  only if something actually gets mangled.
- **Packaging: plain unpack+wrap, not `buildNpmPackage`.** The npm tarball
  ships a fully esbuild-bundled `dist/` with zero runtime dependencies
  (Node >= 22 only). Upstream uses pnpm-lock.yaml, which would have dragged
  in `fetchPnpmDeps` machinery for no benefit. Module:
  `modules/tokenjuice/default.nix` (v0.11.3), registered in
  `modules/default.nix`, installed via `environment.systemPackages` in
  `hosts/king/ai/default.nix` (same slot rtk occupied).
- **Extension: vendored generated file, wired via `extensions` array.**
  `tokenjuice install pi` emits a single self-contained ESM file (runtime +
  config embedded, no CLI call at runtime). Generated adhoc with
  `PI_CODING_AGENT_DIR` pointed at a temp dir, copied to
  `home-manager/king/pi/tokenjuice/tokenjuice.js`, wired as
  `"${./tokenjuice/tokenjuice.js}"` — same pattern as the in-repo
  self-review/disk-cleanup extensions. Removal = drop one array entry.
  Rejected alternatives: home.file into `~/.pi/agent/extensions/` (ai-memory
  pattern; works but auto-discovery is less explicit), live CLI-driven
  install (not declarative — the whole point).
- **CLI stays for recovery tooling**: `tokenjuice cat`, `wrap`, `doctor pi`.
  The extension itself never shells out.

## Update flow

1. Bump `version` + `src.hash` in `modules/tokenjuice/default.nix`.
2. Build: `nix build --impure --no-link --expr '... callPackage ./modules/tokenjuice { }'`.
3. Regenerate: `PI_CODING_AGENT_DIR=$(mktemp -d) <built>/bin/tokenjuice install pi`.
4. Diff generated vs vendored `home-manager/king/pi/tokenjuice/tokenjuice.js`;
   replace; verify `pi -e <file> --list-models` loads clean.
5. Eval smoke + dry-activate; commit.

## Known trade-offs

- `~/.tokenjuice/artifacts` grows unbounded (raw bytes per rewrite). Watch
  it; if it balloons, point `TOKENJUICE_ARTIFACT_DIR` at a sweepable path.
- The extension reads pi's `compaction.enabled` setting and warns when pi
  auto-compaction is disabled; it coexists with pi-smart-compact (different
  layer: tool-result compaction vs conversation compaction).
- Vendored file is a build artifact of upstream — provenance is the header
  comment + this doc, not a lockfile.
- `tokenjuice doctor pi` reports "disabled" — false negative: doctor probes
  only the legacy `~/.pi/agent/extensions/tokenjuice.js` path from the
  vendor installer, not our `extensions`-array store path. Authoritative
  check: `/tj status` in a fresh session, or `pi -e <store file>
  --list-models` loading clean.