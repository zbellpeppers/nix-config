---
name: modules-registry
description: "Use when adding a module or package to ~/nix-config/modules, or self-maintaining a package ahead of nixpkgs — incl. Rust/cargo package gotchas (alsa/oniguruma, cargo vendor, doCheck) and cherry-picking a package out of an external flake (chaotic-nyx, wrapFirefox passthru). Trigger signals: 'add a module', 'modules registry', 'self-maintained package', 'without waiting on nixpkgs', 'package not in nixpkgs', 'no overlay', 'alsa.pc not found', 'RUSTONIG', 'cargo vendor build fails in nix', 'cherry-pick from a flake', 'import one package from chaotic-nyx', 'wrapFirefox'."
---

# modules registry

## When to Use

Creating a new self-maintained module or package under `~/nix-config/modules/`,
or figuring out how the `modules.<name>` bindings work.

## The pattern

`modules/default.nix` is the central registry for everything in that
directory. Each key maps to the `default.nix` entrypoint of a subdirectory.
Some entrypoints are NixOS modules (conf-to-nix, nix-iso); others are package
definitions (dropshade, ...).

(The registry is retired-with-the-tool: archived modules like `scalpel` and
`exiled-exchange` live under `archive/` and are removed from this registry —
full retire procedure incl. the `archive/`-is-gitignored pitfall: skill
`nix-config`, "Retiring config to archive/".)

The registry is exposed via `specialArgs`, so it's available as a bare
`modules` binding in every module. Reference it as `modules.<name>`:

- NixOS module: `modules.conf-to-nix`
- package: `modules.dropshade` (in `environment.systemPackages`)

No call sites ever need to know about the relative path.

**Home-manager side:** `modules` is passed in the NOS `specialArgs`
(`hosts/default.nix` mkHost) but was historically NOT in the
home-manager `extraSpecialArgs`. To use `modules.<name>` from a
home-manager module you must add `modules` to the HM `extraSpecialArgs`
in `hosts/default.nix` (it is now wired).

## Adding a new module/package

1. Create `modules/<name>/default.nix`.
2. Add one line to `modules/default.nix`.
3. `git add -N` the new directory — a flake can't see untracked files, so
   evaluation fails until it's tracked.

## Pitfalls

- Don't import module subdirectories by relative path from call sites —
  always go through `modules.<name>` so the registry stays the single
  source of truth.

## Self-maintaining a package ahead of nixpkgs (no overlay)

Pattern proven with `pi-coding-agent` (track upstream releases without
waiting on nixpkgs):

1. Copy nixpkgs' `package.nix` into `modules/<name>/default.nix`
   (`buildNpmPackage` etc.) and register it in `modules/default.nix`.
2. Don't overlay it — point the program's package option at the
   derivation instead: nixpkgs/home-manager module options like
   `programs.pi-coding-agent.package` are `mkPackageOption`, so
   `programs.pi-coding-agent.package = pkgs.callPackage
   modules.pi-coding-agent { };` in the HM config replaces the
   nixpkgs package with zero overlay machinery. (Verify the option
   exists by grepping the module source in the nixpkgs store path.)
3. Build standalone to fill/verify hashes:
   `nix build --impure --no-link --print-build-logs --expr 'let flake =
   builtins.getFlake (toString ./.); pkgs =
   flake.inputs.nixpkgs.legacyPackages.x86_64-linux;
   in pkgs.callPackage ./modules/<name> { }'`
   — a failed build prints the expected hash. `installCheckPhase`
   (`pi --version`) then passes inside the build.
4. Confirm the wiring: `nix eval --raw
   .#nixosConfigurations.king.config.home-manager.users.zachary.programs.<prog>.package`
   resolves to the store path, plus the usual toplevel eval smoke.

## Cherry-picking one package out of an external flake (proven with firedragon, Dec 2026)

Don't import a rolling-unstable flake (chaotic-nyx) just for one package —
its overlay is monolithic and drags its nixpkgs + a dozen inputs in.
Instead, read the flake's package + overlay source (`git clone --depth 1`,
grep the package dir and the overlay entry) and re-implement it as a
self-maintained module against the pinned nixpkgs. Verify every nonstandard
dep exists first (`nix eval --raw nixpkgs#<attr>.version`). Gotchas hit
while wrapping a `wrapFirefox`-based browser:

- **`wrapFirefox` contract**: it reads `gtk3` and `binaryName` from the
  browser derivation's `passthru` — omit them and the build dies inside
  `make-derivation` ("left operand of the OR operator") or the wrapper
  looks for the wrong `$out/bin/<name>`. Mirror what the upstream package
  puts in passthru (`libName`, `gtk3`, `binaryName`, `applicationName`).
- **ffmpeg override**: upstream did `wrapFirefox.override { ffmpeg_8 =
  ffmpeg_9; }` *before* calling — you cannot pass `ffmpeg` as an argument
  to `wrapFirefox` itself ("called with unexpected argument 'ffmpeg'").
- **`wrapGAppsHook3` is a build hook, not a function** — never call it
  like `wrapGAppsHook3 pkg` in a wrapper.
- **Module layout**: split a fetchurl derivation from the wrapper
  (`unwrapped.nix` + `default.nix`) when upstream does; a module's
  `default.nix` is one derivation.
- **HM files need explicit destructuring**: `home-manager/common/default.nix`
  only took `{ pkgs, ... }` — using `modules.<name>` there requires adding
  `modules` to the function args (it's wired into HM extraSpecialArgs,
  but each module must destructure it).
- **Debugging buried nix errors**: `nix eval`/`nix build` tracebacks often
  point at framework internals; re-run piping through
  `grep -B2 -A4 'error:'` or read the full stderr head — the actionable
  line (e.g. "unexpected argument 'ffmpeg'") is usually buried mid-output.

## Rust/cargo packaging pitfalls (learned on helix-trainer, Dec 2026)

Proven set from packaging a TUI app with ALSA + syntax-highlighting deps:

1. **System libs the build needs go in `buildInputs`, never
   `nativeBuildInputs`** (`alsa-lib`, `oniguruma`, `-dev` outputs).
   Under `strictDeps=1` the pkg-config wrapper's setup hook skips native
   deps, so their `.pc` files never land in `PKG_CONFIG_PATH` →
   "Package alsa was not found" even though the dep looks present.
   Mirror nixpkgs' own audio packages (ncspot, spotifyd).
2. **nixpkgs' cargo setup hook exports `RUSTONIG_SYSTEM_LIBONIG=1`** —
   any crate pulling `onig_sys` (syntect/`regex-onig` etc.) refuses its
   vendored C build; add nixpkgs `oniguruma` to `buildInputs`.
3. **`cargo vendor` trees don't carry files outside the crate dir** —
   e.g. helix-loader's `languages.toml` lives at the repo root. Fetch it
   separately (curl + `nix store prefetch-file` for the hash) and drop it
   into the vendor tree in `preBuild`.
4. **The vendor copy lives at `$NIX_BUILD_TOP/<name>-vendor`, while build
   phases run with `cwd=$NIX_BUILD_TOP/source`.** Nix builders have
   **nullglob on**, so a bad relative glob silently no-ops. Use absolute
   paths in `preBuild` and add a loud existence check (`test -f … ||
   exit 1`) after every drop/copy.
5. **Runtime shared libs**: when the binary links a lib not in king's
   `programs.nix-ld.libraries` (e.g. `libasound.so.2`), wrap with
   `makeWrapper` + `LD_LIBRARY_PATH` in `postFixup` instead of changing
   global nix-ld. Check the current list with
   `nix eval --raw .#nixosConfigurations.king.config.programs.nix-ld.libraries`.
6. **Sandbox-hostile upstream tests**: PID/lock tests ("another live
   instance") can't pass under the build PID namespace. Set `doCheck =
   false` and add an `installCheckPhase` that runs the binary and fails
   only on an unresolved shared library — that's what the wrap actually
   needs proving. Note some TUI apps init audio before arg parsing, so
   `--help` is not a usable smoke test (always exits 1 without a TTY);
   `script`/pty harnesses also fail (cursor-position queries unanswered).
   **Prefer surgical `checkFlags` skips over full `doCheck = false`** when
   only specific tests are hostile (rtk 1.3.0: two `exec_equivalence_test`
   tests skipped, rest still run). Classic tell: test helper stubs with a
   `#!/usr/bin/env bash` shebang never execute in the Nix sandbox (no
   `/usr/bin/env`) — traces come back empty and equivalence assertions
   panic, or "empty on both sides" tests pass vacuously. Verify against
   the test source before blaming the package.
7. **Fill `cargoHash` fast with a background build**: commit a dummy
   `cargoHash = "sha256-..."` placeholder and `nix build` the package in
   the background — a wrong hash fails in seconds with the expected value
   in the error; a right hash compiles (~minutes). Do unrelated wiring
   while it runs, patch the hash on the notification, re-verify with the
   toplevel eval smoke + `dry-activate`, and only then commit — never
   commit a definition with a placeholder hash or an unverified build.
8. **Format before finishing**: run `nixfmt` on every file you touched —
   repo CI expects it, and `nixfmt --check` may flag pre-existing files;
   stash your changes and re-check to tell yours apart.

## App configs that self-rewrite

If an app rewrites its own `~/.config/<app>/config.json` on exit, a nix
store symlink there hits `EROFS` and the app either errors or clobbers.
Either leave it a plain user file or use `xdg.configFile` with
`force = true` and accept the app can overwrite it. Verify which keys the
app actually writes by reading its source (`fn save`/`ConfigStorage`) at
the pinned version before wiring anything.
