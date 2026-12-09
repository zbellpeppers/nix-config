# Split hermes/default.nix into concern modules — design

Date: 2026-12-09 · Status: approved (approach A chosen via clarify) ·

## Intent and why

`home-manager/king/hermes/default.nix` reached 304 lines: ~84 lines of
`extraPlugins` derivations (the highest-churn area — four plugin installs in
recent history) and ~147 lines of `settings`. Split by concern so a plugin
install or a settings edit each touches one small file instead of one
monolith. User direction: "feel free to refactor the entire hermes
directory if needed."

## Goals / non-goals / anti-goals

- **Goal:** behavior-preserving split — merged option values identical
  before/after, proven by JSON eval diff (baseline captured in scratch).
- **Goal:** each plugin file carries its whole story (derivation + any
  settings.plugins.entries grants + companion binary), matching the
  hermes-config skill's extraPlugins/enabled/extraPackages triad.
- **Non-goal:** changing any setting value, plugin version, or pin.
- **Non-goal:** touching `ai-memory.nix`, `mcp.nix`, `skills/`, `docs/`,
  `skins/`, or the `plugins/self-review/` source tree.
- **Anti-goal:** dynamic plugin discovery (`lib.filesystem` + `map import`)
  — magic, hides what's installed; the repo prefers explicit registries.

## Constraints (verified against flake source, `nix/moduleCommon.nix`)

- `settings` is a `deepConfigType` option merged with
  `foldl' lib.recursiveUpdate` across ALL module definitions. Attrset slices
  merge across files, but lists REPLACE — every list-valued key
  (`plugins.enabled`, `plugins.disabled`, `agent.disabled_toolsets`,
  `platform_toolsets.cli`, `skills.external_dirs`) must be declared in
  exactly one file.
- `extraPlugins` / `extraPackages` are plain `listOf` options — they
  concatenate across modules, so per-plugin modules can each contribute.
- Path literals are file-relative: `skills.external_dirs` stays `${./skills}`
  (settings.nix is a sibling of the old default.nix); self-review
  `src ./plugins/self-review` → `./self-review` from `plugins/self-review.nix`.
- New files need `git add -N` (flake eval only sees tracked files).

## Approaches

- **A (chosen) — concern modules:** `settings.nix` (all settings except
  `plugins.*`) + `plugins/default.nix` (imports + allow-list) + one file per
  plugin; `default.nix` keeps root wiring (~75 lines).
- **B (rejected) — conservative:** single `plugins.nix` + `settings.nix` as
  plain functions. Smaller diff, but plugins stay one 84-line block —
  relieves size, not churn.
- **C (rejected) — aggressive:** A plus thematic settings modules (model /
  hygiene / toolsets / display / delegation). 6+ files of 10–40 lines, keys
  scattered; against the repo's trigger-based refactor convention.

## Layout (final)

```
hermes/
  default.nix      # root: imports, unit hardening overrides, programs,
                   # package pin, gateway/backend, workingDirectory,
                   # hermesHomeFiles, environmentFiles, general extraPackages
  settings.nix     # module: settings block except plugins.*
  plugins/
    default.nix    # imports per-plugin modules; owns settings.plugins
                   # .enabled/.disabled (single declaration site)
    advanced-delegation.nix
    rtk-rewrite.nix        # + rtk binary in extraPackages (triad in one file)
    self-review.nix        # + entries.self-review capability/fork grants
    intelligent-tool-break.nix
    self-review/           # existing source tree, untouched
  ai-memory.nix  mcp.nix  skills/  docs/  skins/   # untouched
```

## Verification

- Before/after eval JSON of merged `settings`, `extraPlugins`/`extraPackages`
  pnames, `hermesHomeFiles`/`mcpServers` keys — semantic diff must be empty
  (modulo plugin concat order, which is not semantically significant:
  activation symlinks per-plugin).
- `nix-instantiate --parse` per edited file; eval smoke
  (`toplevel.drvPath`); nix-agent `check(level='dry-build')`.
- Activation stays human (`./rebuild.sh`).

## Left to the builder

- Comments move with their code; the stale NoNewPrivileges policy comment
  (superseded by 3a1a340 "activation is human-only") gets reworded to match.
- Doc updates: INDEX.md lines for the new files (+ rtk line), the
  `hermes-yaml-reference.yml` header pointer, and the `hermes-config` skill
  Layout section.