---
name: xonsh-zed-extensions
description: "Use when maintaining the xonsh Zed extension in nix-config."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [xonsh, zed, tree-sitter, lsp]
    related_skills: [nix-zed-extensions, nix-config]
---

# xonsh-zed-extensions

Xonsh support in Zed: a tree-sitter grammar, an extension (language config + queries), and the xonsh-lsp language server — all defined in nix-config and built with the SwornSystems/nix-zed-extensions builders.

## When to Use

- Adding or changing xonsh support in Zed (grammar, queries, LSP, language config).
- Bumping the pinned xonsh grammar/LSP revisions.
- Zed not highlighting `.xsh` files, or xonsh-lsp not starting in Zed.

## File map

| Path | Role |
|---|---|
| `home-manager/common/configs/zed/xonsh.nix` | Package definitions: grammar, extension, LSP, Python grammar binding |
| `home-manager/common/configs/zed/default.nix` | Wiring only: `extraPackages = [ xonshZed.xonshLsp ]` and the extension in `zed-editor-extensions.packages` |
| `home-manager/common/configs/zed/xonsh-extension/extension.toml` | Extension manifest: `[grammars.xonsh]` ref + `[language_servers.xonsh-lsp]` |
| `home-manager/common/configs/zed/xonsh-extension/languages/xonsh/config.toml` | Language config: `grammar = "xonsh"`, `path_suffixes = [ "xsh" ]`, `line_comments = [ "#" ]` |

The query files (highlights/injections/locals/folds) are NOT in the repo: the build copies them from the pinned grammar tarball (`${grammarSrc}/queries/*.scm`), so they always match the grammar rev.

## Upstream & pins

- Grammar + queries: `FoamScience/tree-sitter-xonsh` — v0.2.3 @ `956a48a6c2a5644ccdb274d918355718b1ea41b5`
- LSP: `FoamScience/xonsh-language-server` — v0.2.3 @ `6afdb3ed77afa875a0f2833718da2a4634d14dc5`. Console script `xonsh-lsp`; default backend is the built-in jedi (no external server needed); root markers `.xonshrc`/`xonshrc`/`.git`.
- Not in nixpkgs: `xonsh-lsp` and the `tree-sitter-xonsh` Python binding (both built via `buildPythonApplication`; the base `python3Packages.tree-sitter` IS in nixpkgs).

## Updating a pin

1. Get the new tag's commit sha (GitHub API `/repos/<owner>/<repo>/tags`).
2. Edit `xonsh.nix`: the `rev` (and the version strings if the tag moved).
3. Set the `hash` to a placeholder (valid base64, wrong value), build, and read `got: sha256-...` from the hash-mismatch error. A hash computed via curl + `nix hash file` may not match what fetchFromGitHub fetches — trust `got:`.
4. `agent-nix-rebuild build` until green. Grammar bumps pick up new queries automatically.

## Verification

1. `agent-nix-rebuild build` (in-sandbox).
2. Extension layout: `fd -H 'zed-extension-xonsh' /nix/store -t d`, then confirm `share/zed/extensions/xonsh/` contains `extension.toml`, `grammars/xonsh.wasm`, and `languages/xonsh/{config.toml,highlights,injections,locals,folds}.scm`. A green build does NOT guarantee `languages/` is present — check it.
3. LSP protocol: drive a minimal JSON-RPC client at `<lsp-store-path>/bin/xonsh-lsp`: initialize → initialized → `textDocument/didOpen` (`languageId: "xonsh"`, text with a syntax error) → expect `textDocument/publishDiagnostics`. Client template + banner gotcha: nix-zed-extensions skill, `references/lsp-verify.md`.
4. Zed wrapper: `fd -H 'zed-editor-wrapped' /nix/store -t f` — the wrapper script must contain the LSP's store `bin` dir (proves `extraPackages` took effect).

## Pitfalls

- `extension.toml` `[language_servers.*]` `language` must EXACTLY match the `name` in `languages/<name>/config.toml`, case-sensitively (the working nix extension uses `language = "Nix"` for `name = "Nix"`). A case mismatch (`language = "xonsh"` vs `name = "Xonsh"`) makes Zed silently NEVER spawn the server — no error anywhere; the fix is a one-character case change. Check Zed's log (`~/.local/share/zed/logs/Zed.log`, `[lsp] starting language server process` lines) to see which servers it actually attempts.
- `cp ${./file} $out/dir/` copies under the HASHED store base name (e.g. `nrbm9f…-config.toml`) — always write an explicit destination filename for single-file refs. Subpaths of a store dir keep their names.
- `buildZedExtension install` bundles only what the manifest declares; `populate` auto-fills `languages` from `languages/*/config.toml`. A missing/misnamed config file yields a silent `languages = []` and a green build.
- The LSP reaches Zed via `programs.zed-editor.extraPackages` — the GUI PATH is not the login-shell PATH.
- After activation, Zed must be fully quit and relaunched (it caches its env from first launch).
- `.xonshrc` files are deliberately NOT associated (config declares only the `xsh` suffix).
