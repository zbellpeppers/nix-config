---
name: mcp-nixos
description: "Use when querying nixpkgs/NixOS data (pkgs, options, store)."
---

# mcp-nixos

Live nixpkgs/NixOS data via the `mcp-nixos` MCP server. Use it before guessing —
your training data lags nixpkgs by months. Prefer it over `nix search`,
search.nixos.org, `gh api`, and scraping the online option manual.

> **Status on this openclaw gateway (verified 2026-12-09):** the mcp-nixos
> MCP server is NOT wired into openclaw's config (`mcp.servers` carries
> ai-memory only) — the `mcp__mcp_nixos__*` tools below are pi/zed-fleet
> tool names and will not resolve in an openclaw session. Fallbacks that DO
> work here: `nix eval --impure --expr` against the flake's nixpkgs input
> (versions, attributes, option defaults), search.nixos.org via `web_fetch`,
> and reading nixpkgs source at the input's store path
> (`(builtins.getFlake "~/nix-config").inputs.nixpkgs.outPath` + `fd`/`rg`).
> To restore the tool surface: add
> `mcp.servers.mcp-nixos = { command = lib.getExe pkgs.mcp-nixos; }` to
> `home-manager/king/openclaw/default.nix` and switch. Everything below
> stays valid as the reference for that (or when reading this in a pi
> session).

## Tools

Two real tools:

- `mcp__mcp_nixos__nix` — everything (params: `action`, `query`, `source`, `type`, `channel`, `limit`, `version`, `system`) — direct
- `mcp__mcp_nixos__nix_versions` — package version history from NixHub.io (`package`, `version?`, `limit?`) — codemode-exposed (call it from a codemode script, not as a direct tool)

Defaults: `channel=unstable`, `source=nixos`, `type=packages`, `limit=20`
(1–100; 1–2000 for flake-inputs/store read). Omit optional params rather
than passing empty strings.

## Intent → call (copy exactly)

| Question | Call |
|---|---|
| Is package X in channel Y? | `{"action":"info","query":"X","channel":"Y"}` |
| Search packages | `{"action":"search","query":"X"}` |
| NixOS options | `{"action":"search","query":"X","type":"options"}` |
| One option's details (type/desc/default) | `{"action":"info","query":"X","type":"option"}` |
| home-manager / darwin / nixvim / nvf options | `{"action":"search","query":"X","source":"<src>"}` |
| Walk an option tree by prefix | `{"action":"browse","query":"prefix","source":"home-manager"}` |
| Programs a package provides | `{"action":"search","query":"X","type":"programs"}` |
| Which channels exist | `{"action":"channels"}` |
| Package/option counts | `{"action":"stats"}` |
| Binary cache for X | `{"action":"cache","query":"X"}` (+ `version`, `system`) |
| NixOS wiki | `{"action":"search","query":"X","source":"wiki"}` |
| nix.dev docs search | `{"action":"search","query":"X","source":"nix-dev"}` |
| Read a nix.dev page | `{"action":"info","query":"tutorials/nix-language","source":"nix-dev"}` |
| Flake inputs of the current project | `{"action":"flake-inputs"}` |
| ls / read inside a flake input | `{"action":"flake-inputs","type":"ls","query":"nixpkgs"}` |
| ls / read a /nix/store path | `{"action":"store","type":"ls","query":"/nix/store/..."}` |
| Version history | `nix_versions {"package":"X"}` or + `"version":"18.0.0"` |

Notes from the tool description (verified): for `source=nvf` canonical paths
are `vim.*` — the `programs.nvf.vim.*` / `programs.nvf.settings.vim.*` spellings
are normalized automatically. nix.dev `info` query may be a bare docname
(`tutorials/nix-language`), the search-result URL, or a rendered `.html` URL.

## What you get back

- **info package** → name, version, description, homepage, license.
- **search** → "Found N ..." + `name (version)` + description, N = limit.
- **info option** → type, description, **default value**.
- **browse** → "prefix 'P' (K found)" + first ~100 entries + "and K−100 more".
- **channels** → per channel: indexed doc count, branch, branch HEAD (upstream
  tip, best-effort, cached ≤10 min — the *index* may be a few commits behind;
  label which you're comparing against).
- **flake-inputs** → dotted input name + store path for the **current project**
  (42 inputs for ~/nix-config); `source` can point at a different flake dir.
- **store / flake-inputs ls** → entries with sizes; **read** → full file text.
- **cache** → per system: store path, CACHED/MISSING, download/unpacked size,
  compression (zstd).
- **nix_versions** → total + recent (version, date, nixpkgs commit, attribute);
  with `version` → the exact commit + attribute that shipped it
  (e.g. nodejs 18.0.0 → `24c33ab…`, attribute `nodejs-18_x`).

## Pitfalls (tested 2026-12-02)

- **`source: "flakes"` is broken** — upstream 404 from search.nixos.org.
  Use `source: "flakehub"` for flake discovery (owner/name + description + URL).
- **`browse` is not for NixOS** — rejected with an actionable error pointing at
  `search type=options` / `info type=option`. Browse works for
  home-manager, darwin, nixvim, nvf, noogle only.
- **`browse` ignores `limit`** — a broad prefix (`programs`) lists ~100 of
  3,396; narrow prefixes return everything (`programs.git` → all 22).
- **nix.dev `info` returns full page markdown** — can be 50 KB+
  (tutorials/nix-language was 51 KB → spillover file; page it with read_file).
- nix.dev `search` is loose/semantic — be precise or results rank weakly.
- `search type=programs` can repeat a row per program (git-with-svn listed 3×).
- Ambiguous pnames: `info` matches the exact attribute path first, then pname;
  the canonical attribute wins (firefox → 161.0, not firefox-esr).
- Errors are clean and trustworthy: `Error (NOT_FOUND): Package 'X' not found`.
- **Never conclude "not in nixpkgs" from `nix search nixpkgs <term>`** — it
  does loose substring matching and buries the real package (searching
  "oil" surfaced soil/boilr/autosubst2 while missing `oils-for-unix`).
  Confirm absence with `info` (exact attribute match), not search output.
- **A failed attribute lookup ≠ absence, and ≠ "not installed".**
  `nix eval nixpkgs#<name>.version` erroring (or `info` NOT_FOUND on the
  bare name) doesn't prove the software is unpackaged — binaries often
  ship as `<name>-bin` / `<name>-wrapped` / versioned attributes (query
  "mojo": no such attribute, but `mojo-bin` 1.2.0 is the real package).
  Try `<name>-bin` and `search` before concluding. Also check the local
  machine first — `command -v <exe>` and `ls /run/current-system/sw/bin/`
  — the user may already have it installed; a wrong "mojo not in nixpkgs /
  needs a special toolchain" premise (it was `mojo-bin`, already on PATH)
  produced a whole wrong analysis.
- Channels as of 2026-12: 25.11, 26.05, 26.11, beta, unstable; `stable` = 26.11.

## When not to use

- Live local system state (installed units, running services) — that's the
  machine, not an index.
- "Which package provides file X on this box" → `nix-locate` (see nix-config).
- Reading store paths by *name* → `fd -H 'pattern' /nix/store` is faster;
  use `store` actions when you already have an explicit path.
