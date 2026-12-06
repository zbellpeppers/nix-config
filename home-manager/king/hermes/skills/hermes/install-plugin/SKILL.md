---
name: install-plugin
description: "Use when installing a Hermes plugin in nix-config."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [hermes, plugins, nix]
    related_skills: [nix-config, hermes-config, create-hermes-skills]
---

# install-plugin

## When to Use

Installing or setting up a Hermes plugin (marketplace page, catalog entry, or GitHub repo) on king. All plugins are declarative in nix-config — never `hermes plugins install` (it pips into the immutable store venv and is lost on every rebuild).

## Procedure

1. **Research the pinned source.** Marketplace page: `https://hermes-agent.nousresearch.com/marketplace/<id>` (read via `mcp__mcp_searxng__web_url_read`). It names a *reviewed commit* — pin that exact rev, not a branch. From the repo at that rev read:
   - `plugin.yaml` — manifest; `name:` is what `plugins.enabled` matches; `pip_dependencies:` signals a pip-based plugin.
   - `pyproject.toml` (pip-based plugins) — package name, deps, and `[project.entry-points]` (`hermes_agent.plugins`, `hermes_agent.memory_providers` groups).
   - README — config keys, env vars (embedding/LLM endpoints), service requirements.
   - For memory providers, the core `find_provider_dir` (site-packages `plugins/memory/__init__.py`) resolves `<category>.provider` **by directory name** first, then by pip entry point.

2. **Pick a layout:**

   | Plugin type | Layout |
   |---|---|
   | Pure directory plugin, tools-only | `extraPlugins` entry (Pattern A) |
   | Directory plugin selected by a category (`memory.provider`, `context.engine`, `cron.provider`) | plain-named `home.activation` symlink (Pattern A′) |
   | pip-based (`pip_dependencies` / entry points in pyproject) | venv packages via `extraPythonPackages` (Pattern B) |

3. **Pattern A** — one directory per plugin: `home-manager/king/hermes/plugins/<name>/default.nix`. Each file takes `{ pkgs }` and returns `{ name; src; plugin; }`:
   - `name` — the registered plugin name (manifest `name:`); feeds the derived `plugins.enabled`;
   - `src` — the raw fetch/source tree (for cross-refs: bundled skills, desktop UI links);
   - `plugin` — a package (runCommand) that becomes the `extraPlugins` entry.
   ```nix
   { pkgs, ... }:
   let
     src = pkgs.fetchFromGitHub { owner = "..."; repo = "..."; rev = "..."; hash = "..."; };
   in
   {
     name = "<manifest name>";
     src = src;
     plugin = pkgs.runCommand "<manifest name>" { } ''
       mkdir -p $out
       cp -r ${src}/<subdir>/. $out/
     '';
   }
   ```
   The tree needs `plugin.yaml` **and** `__init__.py` at its root (the module asserts `plugin.yaml`; the loader requires `__init__.py`). `lib.getName` of the runCommand becomes the directory name under `$HERMES_HOME/plugins/nix-managed-<name>` — name the runCommand after the manifest `name:`.
   The main `default.nix` wires everything in one place: a `pluginDirs` attrset (key → `./plugins/<dir>`), `pluginDefs = lib.mapAttrs (_: d: import d { inherit pkgs; }) pluginDirs`, then `extraPlugins = lib.attrValues (lib.mapAttrs (_: p: p.plugin) pluginDefs)` and `plugins.enabled = [ <bundled names> ] ++ lib.attrValues (lib.mapAttrs (_: p: p.name) pluginDefs)` — do NOT hand-maintain the enabled list.

4. **Pattern A′** — category-selected directory plugins. `nix-managed-<name>` breaks `<category>.provider` lookup (resolved by directory name). Instead symlink the source under its bare name; activation only prunes `nix-managed-*`, so it survives:
   ```nix
   home.activation.zzLink<Name>Plugin = ''
     run mkdir -p ${config.home.homeDirectory}/.hermes/plugins
     run ln -sfn <src> ${config.home.homeDirectory}/.hermes/plugins/<name>
   '';
   ```
   `zz` prefix sorts after the writeBoundary block. Precedent: openviking (git history, commit `7127bb1`).

5. **Pattern B** — pip-based plugins into the sealed venv:
   ```nix
   package = (inputs.nix-hermes.lib.mkHermesAgent { /* ... */ }).override {
     extraPythonPackages = [ pkgA pkgB ];
   };
   ```
   `mkHermesAgent`'s returned package carries a custom `override` that re-applies its finalize, so `.override { extraPythonPackages = ... }` flows into the upstream `hermes-agent.nix` kwarg (documented there: `pkgs.hermes-agent.override { extraPythonPackages = [...]; }`).
   The same override works on the **upstream hermes-agent flake** package: `inputs.hermes-agent.packages.<sys>.default.override { extraPythonPackages = [...]; }` (documented in the header of its `nix/hermes-agent.nix`). Upstream's `packages.default` is the `full` variant (all optional groups, per `nix/packages.nix`), and the version stamp defaults to `0.0.0` — include `version = "<release>"` in the override. The venv's locked interpreter is `passthru.python` (its `pythonLock.nix` reads the repo's `pm/lock.json` → `packages.python.version` → the `pkgs.python3NN` family); build every extra with that interpreter's `pkgs`.
   Build each PyPI package with:
   ```nix
   pkgs.python3Packages.buildPythonApplication {
     pname = "..."; version = "...";
     src = <pinned fetchFromGitHub subtree>;
     format = "pyproject";
     nativeBuildInputs = [ pkgs.python3Packages.setuptools ];
     dontCheckRuntimeDeps = true;
     propagatedBuildInputs = [ <nixpkgs python deps> ];
   }
   ```
   `dontCheckRuntimeDeps = true` is required whenever you omit a dep the wheel metadata declares (see the collision pitfall) — nixpkgs' `python-runtime-deps-check-hook` fails the build demanding the omitted package. There is no `pythonRuntimeDepsCheck` attr; unknown attrs are silently ignored.
   Entry points in the venv register the plugin/provider — no `extraPlugins` directory needed. Memory providers are `kind: exclusive` (auto-detected from `MemoryProvider`/`register_memory_provider` markers in the first 8 KiB of the module) — the PluginManager skips them and they activate solely via `<category>.provider`; no `plugins.enabled` entry.

6. **Secrets** the plugin needs (API keys): ragenix — add `secrets/<name>.age` (recipients `zachary` + `king` per `secrets/secrets.nix`), declare it in `hosts/king/secrets/default.nix` under `age.secrets`, and add `/run/agenix/<name>` to the hermes `environmentFiles`. The `agenix` CLI on this box is ragenix (drop-in): seed plaintext non-interactively with `agenix --edit <file>` and a scripted `$EDITOR`.

7. **Wire settings + env**: `settings.<category>.provider = "<name>"`; non-secret env in the hermes `environment`; keys via the secret file. For plugins with embedding/LLM endpoints, read the package source for the config > env > default precedence before assuming defaults; radiance (vLLM, `127.0.0.1:8000/v1`) is the usual local endpoint.

8. **Track + validate**: `git add -N` the new/changed files, then `agent-nix-rebuild build` (the venv collision check runs inside the hermes package build and fails loudly there). Human activation is the user's `./rebuild.sh`.

## Pitfalls

- **Repo-local plugins:** `extraPlugins` is typed as a list of `package`s — a bare source path fails evaluation ("not of type `package`"). Wrap it in the plugin's OWN `plugins/<name>/default.nix` as a runCommand: `cp -r ${./.}/. $out/`, with the tree (plugin.yaml + __init__.py) kept in the repo. Nix syntax gotcha: a bare `.` is NOT a valid path literal in value position (`src = .;` → "syntax error, unexpected '.'") — write `./.`. The runCommand name must match the manifest `name:`; the file's `name` field feeds `plugins.enabled` (no manual list entry). Precedent: the `home-manager/king/hermes/plugins/<name>/` dirs (e.g. `advanced-delegation/`); `extraPlugins` entries land as `plugins/nix-managed-<name>`).
- **Plugins that shell out to an external CLI** (tokenjuice): the binary must go in `services.hermes-agent.extraPackages = [ pkgs.<bin> ]` — the ONE channel that reaches the gateway unit's curated PATH (the unit does NOT inherit the system environment PATH; it only sees extraPackages + a fixed core set). `environment.systemPackages` or `home.packages` leave the plugin silently failing open with a one-time "binary not on PATH" warning. Precedent: `home-manager/king/hermes/tokenjuice/` (documents the topology).

- **`pypaBuildPhase: Backend 'X' is not available`** (e.g. `setuptools.build_meta`): a `format = "pyproject"` build needs the build backend in `nativeBuildInputs` (`[ pyPkgs.setuptools ]`) — a bare `buildPythonPackage` does not pull it in. This is the failure that stalls a first `buildPythonPackage` build.
- **Collision check:** the hermes package's `installPhase` walks the full `requiredPythonModules` closure of `extraPythonPackages` and fails the build if any dist-info name already exists in the sealed venv (e.g. `PyYAML`). Declare `propagatedBuildInputs` explicitly and omit deps the venv already has — they're present at runtime. Omitting a dep the wheel metadata declares then trips the package's own `python-runtime-deps-check-hook` — silence it with `dontCheckRuntimeDeps = true`.
- **fetchFromGitHub hashes:** set `hash = ""`, build, take the SRI from the error; `nix-prefetch-url` output gets mangled in transcripts (truncated/wrong length).
- `plugins.enabled` matches manifest `name:` / directory-name spellings, not the catalog id.
- A directory plugin under `extraPlugins` named `nix-managed-<x>` is invisible to `<category>.provider` selection — use Pattern A′.
- fastembed/onnxruntime-style heavy extras: skip them when an API endpoint covers the feature — the import is usually lazy and it shrinks the collision surface.

## ai-memory reference (system service + hooks/MCP — not a venv plugin)

Memory is ai-memory (flake input `ai-memory`, pinned tag), wired as a **system service**, not a hermes plugin — none of the Patterns above apply, and there is no `memory.provider`:

- **Server** — `hosts/king/ai/ai-memory.nix` (`services.ai-memory`): hardened systemd unit running as zachary (hermes' hooks/bridge share the user, so the tokenless loopback server's state is readable), data dir `/var/lib/ai-memory`. Consolidation LLM → radiance `qwen` via openai-compat (key from `llm_api_key_file = /run/agenix/radiance_api_key`); embeddings → the llama.cpp `qwen3-embedding` sidecar (`:9931`, 1024-dim).
- **Hermes wiring** — lifecycle hooks + `hooks_auto_accept` (settings.nix), the `mcp-bridge` stdio MCP server (mcp.nix), routing skills (`skills/ai-memory/ai-memory-*`). `memory_enabled`/`user_profile_enabled` stay false (built-in flat-file memory off).
- **Package/module** — `inputs.ai-memory.nixosModules.default` (registered in `hosts/default.nix` extraModules); binary is `inputs.ai-memory.packages."x86_64-linux".default`.
