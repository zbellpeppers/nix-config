---
name: nix-zed-extensions
description: "Add Zed languages/grammars/LSPs to nix-zed-extensions."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux]
metadata:
  hermes:
    tags: [DevOps, Nix, Zed]
---

## When to Use

Use when adding a new language, tree-sitter grammar, or language server (LSP) to the SwornSystems/nix-zed-extensions repo.

## Layout rules
- Everything in `generated/` (extensions/grammars JSON) is auto-synced from the Zed registry — never hand-edit it (wiped on `nix-zed-extensions sync`).
- Hand-maintained packages: create `pkgs/<name>/default.nix`, expose via `overlays/default.nix` (`final.callPackage ../pkgs/<name> {}`), then list in `flake.nix` `packages`.
- The flake only sees git-tracked files: `git add` new `pkgs/` before building/evaluating.

## Zed extension layout (from zed-industries/zed docs/src/extensions/languages.md)
- `extension.toml`: `id/name/version/schema_version`; `[grammars.<name>]` {repository, rev}; `[language_servers.<id>]` {name, language}.
- `languages/<name>/config.toml`: `grammar` (required, names a [grammars.*]), `name`, `path_suffixes`, `line_comments`.
- Query files (highlights.scm, injections.scm, locals.scm, brackets/indents/outline.scm) live in `languages/<name>/` NEXT TO config.toml — NOT in the grammar package.
- `buildZedGrammar` compiles ONLY the wasm (wasi-sdk + clang, `-Wl,--export=tree_sitter_<name>`); it does not bundle queries.
- `buildZedExtension` takes `src` (dir with extension.toml + languages/) + `grammars=[...]; the CLI `populate` auto-fills the manifest, `install` bundles files and symlinks grammar dirs into `grammars/`.
- Extensions do NOT bundle LSPs: `[language_servers.*]` only names the binary, which must be on the user's PATH.

## Hashes & Python LSPs
- fetchgit needs a sha256. Compute by building with a placeholder `sha256:` hash (valid base64, wrong value) and reading the `got: sha256-...` line from the error.
- A hash computed by `curl -L https://api.github.com/repos/.../tarball/<rev>` + `nix hash file` may NOT match what fetchFromGitHub fetches (same URL, different bytes observed) — trust the `got:` line from the hash-mismatch error.
- Python LSP: `python3Packages.buildPythonApplication { format="pyproject"; build-system=[ pkgs.python3Packages.hatchling ]; }` (use `build-system=[setuptools]` for setup.py-based pkgs). List deps in `propagatedBuildInputs`; `doCheck=false` to skip.

## Pitfalls
- `cp ${./file} $out/dir/` names the file after its HASHED store base name (e.g. `nrbm9f…-config.toml`) — always give an explicit destination filename for single-file refs (`cp ${./config.toml} $out/languages/xonsh/config.toml`). Subpaths of a store dir (e.g. `${src}/queries/*.scm`) keep their names and are fine.
- `buildZedExtension` bundles only what the manifest declares: `install` copies `manifest.languages` entries, which `populate` auto-fills from `languages/*/config.toml`. If that config file is missing/misnamed, `languages = []` stays silent and the build is still GREEN — always confirm `languages/<name>/` exists in the output.

## Verify
- `nix build .#<pkg>` (also `.#<pkg>.grammar` for grammars). Confirm `result/share/zed/extensions/<id>/` has extension.toml + grammars/*.wasm + languages/<name>/{config.toml,*.scm}.
- nix-prefetch-git is usually absent; use the placeholder-hash build trick.
- For a language server, confirm it actually emits diagnostics over the LSP protocol (see references/lsp-verify.md) — a green build does not prove the server starts or reports diagnostics. When an editor shows no diagnostics, test the server directly FIRST: most "LSP doesn't work" cases are editor-launch (binary not on the GUI PATH, Zed not restarted after activation, language not associated), not a server bug.
- LSP method names are fully qualified (`initialize`, `initialized`, `textDocument/didOpen`, `textDocument/publishDiagnostics`). A hand-written client must send the same qualified names, and pygls keys each feature by that exact string — a bare `didOpen` or `publishDiagnostics` reads as "unknown method" and yields false negatives.

## nix-config repo gotchas (Beppers flake)
- Common config modules nested under `home-manager/common/default.nix`'s `imports` do NOT resolve `pkgs`/`inputs` as free variables (they error "undefined variable"). Bind them explicitly in the signature (`{ pkgs, lib, ... }: { }`, like helix/alacritty configs) OR reference the package from a module that has it. Flake inputs are available in `hosts/default.nix` per-user imports (where `inputs` is a NixOS special arg), not in nested common configs — add flake home-manager modules there, e.g. `inputs.nix-zed-extensions.homeManagerModules.default`.
- Overlay attr names collide with nixpkgs! Defining `xonsh` in an overlay OVERRIDES nixpkgs's `xonsh` (the shell), which breaks `programs.xonsh` (`cfg.package.override`). Name your extension attr distinctly, e.g. `xonsh-extension`; the extension's internal `id`/`name` in extension.toml can still be `xonsh`.
- To build a package from the config without the flake `.#` resolution quirk (which prepends `packages.<system>.`), use `nix build "/home/zachary/nix-config#nixosConfigurations.king.config.system.build.toplevel"` (path form, NO leading `#`), or apply overlays to `inputs.nixpkgs.legacyPackages.x86_64-linux` via `base.extend (base.lib.composeManyExtensions [...])` in a standalone `nix-build --impure` expr.
- Git flake: new files must be committed before the flake can `import` them (dirty snapshots can't see untracked/new files). Use explicit `.nix` in imports (`import ../overlays/xonsh.nix`).
