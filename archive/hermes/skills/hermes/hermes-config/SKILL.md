---
name: hermes-config
description: "Hermes nix section: layout, reasoning, pitfalls, verify."
author: "Zachary Bell Peppers"
version: "2"
metadata:
  hermes:
    tags: [hermes, configuration, nixos, radiance, nix]
    related_skills: [nix-config, install-plugin, radiance-fleet]
---

# Hermes config (king)

## When to Use

- Any edit/add under `home-manager/king/hermes/` — modules, plugins, skills, settings, env.
- Questions about *why* the section is shaped the way it is.
- Verifying Hermes' effective configuration on king.

Agent-facing reference (the user reads the nix files directly). Dense on purpose; when advising the user, translate the relevant part into plain what-and-why.

## Layout

`home-manager/king/hermes/` is a map over single-concern files:

| File | Owns | Kind |
|---|---|---|
| `default.nix` | nothing — imports the submodules below | map, no logic (~30 lines) |
| `service.nix` | how hermes *runs*: gateway unit, CLI/desktop programs, `extraPackages`, ragenix env files, workspace, desktop link, LCM/MNEMOSYNE env | module → `services.hermes-agent` (core), `programs.hermes-agent`, one `home.activation` |
| `settings.nix` | the app config: `services.hermes-agent.settings` → rendered `config.yaml` | module |
| `mcp.nix` | `services.hermes-agent.mcpServers` (4 servers) | module |
| `skills/default.nix` | **sole owner** of `home.file` for skills/skins/plugin-bundled skills + the `skillsWipe` activation | module |
| `python.nix` | sealed-venv mnemosyne extras, built against the venv's locked interpreter | plain function `{hermesBase; extraPythonPackages}` |
| `plugins/default.nix` | registry: maps the 5 plugin dirs to `{name; src; plugin}`; `plugins.enabled` is derived from it | plain function |
| `plugins/<name>/default.nix` | one per plugin (advanced-delegation, lcm-x, mnemosyne-nudge, tokenjuice, mnemosyne-dashboard); returns `{name; src; plugin}` | plain function |
| `tokenjuice/default.nix` | the tokenjuice CLI via `services.hermes-agent.extraPackages` | module |
| `docs/` | SOUL.md, AGENTS.md (hermes-scoped docs installed to the workspace) | data |

Adjacent, outside the section but touched by it:

- `modules/tokenjuice/` — npm-tarball build of the tokenjuice CLI (+ `update-hashes.xsh`).
- `hosts/king/ai/radiance/` — local vLLM fleet (skill: `radiance-fleet`).
- ragenix — secrets/env under `/run/agenix/`.

## Reasoning (why it is shaped this way)

- **Single concern per file.** Each file declares exactly one option subtree. Nix merges definitions from several modules as long as they set *different* sub-keys — that is why three files can touch `services.hermes-agent` (core / `.settings` / `.mcpServers`) without conflict. Never widen a file's scope for convenience; split it.
- **Module vs plain function.** A module (`{ config, pkgs, ... }:`) exists to *declare options*. A file that only computes a value feeding one option (python.nix, plugins/default.nix, each plugin) is a plain function in a let-in. Don't promote to module by reflex.
- **The map has no logic.** Any logic in `default.nix` means a file is missing.
- **Derived lists, not hand-kept lists.** `plugins.enabled = map (p: p.name) pluginDefs` — any list a registry already encodes is never hand-maintained.
- **Per-plugin directories.** A plugin is `plugins/<name>/default.nix` returning `{name; src; plugin}`; adding one = new dir + one line in the `pluginDirs` attrset. Skill `install-plugin` has the pattern.
- **Lambda params are words, not letters.** `dir:`, `name:`, `entryType:`, `skill:` — a param name says what it binds; single letters (`d:`, `t:`, `s:`, `n:`) do not appear in this section. The one exception is `_` as the *unused* placeholder (e.g. `mapAttrs' (name: _: …)` where the type slot is ignored) — a name there would lie.

## Pitfalls (field-tested)

- **File imports need the extension.** `import ./python` fails with "Path … does not exist in Git repository" when the file is `python.nix`; `import ./plugins` works only because it is a *directory* (resolves `default.nix`).
- **`src = .;` is not Nix.** The self path is `src = ./.;`.
- **Live copies are read-only store symlinks.** `~/.hermes/skills/…` and installed files point into `/nix/store` — editing there fails ("Read-only file system") and is lost on rebuild. Edit the repo file.
- **New files need `git add -N`.** The flake source is git-based; untracked files vanish from evaluation.
- **`write_file` pagination guard:** a file previously read with offset/limit must be fully re-read before a rewrite; on refusal, do the full read, then retry.
- **Eval paths are home-manager-level.** From the system flake: `.#nixosConfigurations.king.config.home-manager.users.zachary.{services,programs,home}.hermes-agent*` — not the NixOS-level `config.services.hermes-agent` (a different, empty namespace).
- **Sealed venv:** python.nix's extras must build against the venv's locked interpreter — the reason it is a separate plain function, not a package list.
- **`extraPackages` is the only channel to the gateway unit's PATH.** A plugin that shells out to a CLI needs the binary there; `home.packages` alone misses the unit.
- **Plugin dir name ≠ registered name.** The registered name comes from the plugin's `plugin.yaml` (dir `lcm-x` registers as `hermes-lcm-x`). `plugins.enabled` derives from the `name` field — check the yaml, not the folder.
- **Tag pins over commit hashes.** Prefer `rev = "vX.Y.Z"` when a tag exists; commit hashes only when no tag does.
- **tokenjuice version lives in two places.** `version` in `modules/tokenjuice/default.nix` (npm tarball) and `rev`+`hash` in `plugins/tokenjuice/default.nix` (GitHub source of the python integration). Bump both.
- **`home.activation` scripts run on the user-manager session PATH**, whose system-profile part is the *previous* generation mid-switch; use coreutils or `home.packages` tools in activation scripts, never system-profile packages added in the same switch.
- **Duplicate skill dirs with the same declared `name:`** collide with the nix-managed symlink and break loading; skillsWipe removes unmanaged dirs at activation.

## Verify a structural change

For moves/refactors of the section (not value changes):

1. **Before** the edit, eval the four slices to files: `nix eval --json .#nixosConfigurations.king.config.home-manager.users.zachary.{home.file, home.activation, services.hermes-agent, programs.hermes-agent}`.
2. **After**, re-eval and diff with store-path hashes masked: `jq -S . a.json | sed -E 's/[a-z0-9]{32}-[a-zA-Z0-9._+-]+/H/g'` then `diff`. Hashes churn whenever the repo tree changes (harmless); any other difference is a behavior change.
3. `agent-nix-rebuild build` (inert, pre-authorized). Activation is the human's `./rebuild.sh`.

A green build is necessary, not sufficient: the build happily compiles a *changed* config — only the slice diff proves behavior-identity.

## Scope & Gates

- **Advisory-first hold**: for advisory questions ("how does X work", "are there settings worth setting"), verify, explain and recommend — then STOP and wait. Do not wire settings into the section (the right sub-file per Layout) or `~/.hermes/config.yaml` until the user explicitly asks. The user interrupts and holds mid-task repeatedly; treat every hold and stop as final.
- Never hand-edit `~/.hermes/config.yaml` or .env. The repo copy is the source of truth; activation writes the live config. Activation also stamps a `.managed` marker that makes `hermes config set` decline writes — don't fight it; declare the setting in `settings.nix` and rebuild instead.
- Activation **deep-merges** `settings` into the on-disk `config.yaml`; it does not overwrite. `moduleCommon.nix` `mkStateScript` runs the `hermes-config-merge` ruamel.yaml deep merge — Nix keys override matching on-disk keys, every other key survives (including runtime edits from `hermes config set` and the TUI/desktop settings panes). The only full-overwrite path is the separate `configFile` option (a raw file path), never `settings`. So a rebuild never clobbers keys you didn't declare: set a value by declaring it in `settings`, and runtime-added keys persist.
- Never print secrets. Don't inspect `/run/agenix/*`; rely on the known `radiance_api_env` pattern (`key_env: RADIANCE_API_KEY`).
- `service restart` and activations (switch/test/boot) are human-only. In-agent validation is `agent-nix-rebuild build` (rootless toplevel `nix build`, pre-authorized); in the sandbox the setuid path cannot escalate (NoNewPrivs), so dry-activate is unavailable here — the user activates from their own shell. Never `test`/`nrs`, never `systemctl --user restart hermes-agent`.
- Skills/skins: repo-managed under `home-manager/king/hermes/skills/`, edit the repo copy, never the live symlink; new entries need `git add -N` (untracked files break flake evaluation). Keep exactly one dir per skill name — an orphaned duplicate (e.g. a stray `.bak` copy) that declares the same `name:` collides with the nix-managed symlink and breaks loading; remove it.

## Skill provenance (king)

To classify what a skill _is_ on this box (bundled / nix-managed / local / plugin), resolve it — never trust the folder name:

1. **Symlink test (nix-managed):** `ls -la ~/.hermes/skills/<category>/<name>`. A symlink into `/nix/store/*-home-manager-files/.hermes/skills/` is nix-managed — edit the repo copy under `home-manager/king/hermes/skills/`, never the live symlink. The nix source dir is the inventory of what's managed; every home-manager-files symlink is in it.
2. **Bundled test:** a skill is built-in iff its _declared_ `name:` (frontmatter `name:`, not the folder) appears in `.bundled_manifest`. Cross-reference declared names, not folder names.
3. **Else it's local:** a real directory on `/home` that is neither a home-manager symlink nor in the manifest is a local/custom skill. The curator ledger (`~/.hermes/skills/.curator_ledger.jsonl`) records these under their local `path`.
4. **Plugins:** skills from a plugin (`plugin:<plugin>:<name>`) may ship no on-disk `SKILL.md` — they load from the plugin manifest. A plugin that is itself nix-managed (e.g. `nix-managed-advanced-delegation`) counts as nix-managed, not local.

Pitfalls:

- **Folder ≠ `name:`.** `hermes-agent.rollback-broken/` declares `name: hermes-agent`; a directory's name and its frontmatter `name:` can differ. Classify by the declared name or you misfile a duplicate as a distinct skill.
- **`.bak` / duplicate dirs collide.** A stray copy that declares the same `name:` as a nix-managed skill collides with its symlink and breaks loading — see the Skills/skins gate; remove it.
- **Epoch timestamps (`Dec 31 1969`) are not proof of nix-management.** They signal a dir unpacked from an archive/plugin, not its provenance — the symlink check is the test.

## Verify before claiming

|- The live `~/.hermes/config.yaml` shows what's configured, not what Hermes resolves. `config-reference.nix` (in the repo) documents options and their defaults, not the effective value.
|- For **store path** lookups — which packages contain a file matching a path (`nix-locate 'bin/foo'`) — use **nix-locate** (`programs.nix-index`; `nix-index` builds the DB, `nix-locate` queries it): instant instead of walking ~85k `/nix/store` paths. It is a _path_ search, not content, and the DB must be built and kept in sync with nixpkgs. To instead find a store path _by name_ (`hermes-agent`), use **fd** (`fd -H 'hermes-agent' /nix/store`) — sub-second to ~9s wall, always current. This complements (does not replace) grepping a _known_ store path when you've already resolved one.

- Before recommending a key, verify the installed code actually reads it: the installed package is the `/nix/store/*hermes-agent-*` path (version suffix depends on packaging — upstream reports `0.0.0`, the lean `nix-hermes` wrapper stamps the real release) with bin/lib (never the `.drv`); grep `lib/python*/site-packages` for the key name. `config-reference.nix` is a mirror of the upstream _example_ — it shows where a key belongs, not where the code reads it — and a key present in the rendered yaml (including legacy keys left next to live ones) does not make it effective. Config keys are **nested and exact**: a flat, wrong, or typo'd key is silently dropped, never an error, so the built-in memory provider is `memory.provider` (not the flat `memory_provider`); to use it, leave `memory.provider` unset or `""` — built-in is the default whenever `memory_enabled` is on, so a value like `built-in`/`default`/`builtin`/`none` is redundant. Set `memory.provider` only to an external plugin name (e.g. `openviking`) to add one alongside built-in. Reasoning effort is `agent.reasoning_effort` (nested under `agent`, not under `model`) — grep for the exact read site (`config.get("memory").get("provider")`) to confirm nesting, not just the key name.
- To confirm a resolved value, invoke the installed hermes python with the store site-packages on `sys.path` and the same resolver the agent uses, e.g. `agent.model_metadata.get_model_context_length('inkling', base_url='http://127.0.0.1:8000/v1', provider='radiance')`. Compare with `/v1/models` (`max_model_len`); when the endpoint omits it, the resolver falls back through hardcoded catalogs and a generic 256K default. Probe: `source /run/agenix/radiance_api_env && curl -s -H "Authorization: Bearer ${RADIANCE_API_KEY}" http://127.0.0.1:8000/v1/models` (never print the key). The venv with all deps is `/nix/store/*hermes-agent-env/bin/python` (the bare store site-packages lacks `ruamel`).
- To confirm a _synthetic_ override takes effect (e.g. `model_overrides.radiance.ornith.context_window=131072`), monkeypatch the loader, do not build a config dict and pass it: the resolver functions (`get_model_context_length`, `_override_context_window`) take no `config` argument and read the live config via `hermes_cli.config.load_config_readonly`. Patch `hermes_cli.config.load_config_readonly = lambda: <synthetic_cfg>` before calling the resolver, or the override silently never applies and you read the un-overridden value. `load_config_readonly` is re-imported at each call site, so patching the module attribute is picked up.
- If `/v1/models` reports `max_model_len`, trust it; if it doesn't, pin `context_length` in the provider entry.

### Known dead keys (0.23.5)

- `model.reasoning` — no-op (dead key). The single reasoning-effort chokepoint is `agent.reasoning_effort` (+ per-model `agent.reasoning_overrides`, read by `hermes_constants.resolve_reasoning_config`); levels are `none/minimal/low/medium/high/xhigh/max/ultra`, clamped per provider/model to what the route supports. Confirm any reasoning key against the installed source before trusting it — a wrong/flat/typo'd key is silently dropped, never an error.
- `agent.verify_on_stop: "auto"` — sentinel deprecated in this version (a config migration resets it to `false`); use `true`/`false`.

## Procedure

1. Read the repo map (`default.nix`), then the sub-file you're about to touch per Layout, then `~/.hermes/config.yaml`, then `config-reference.nix` for the sections that matter.
2. Verify the effective value via the resolver (above) — don't quote memory or config-reference defaults as live truth.
3. Explain briefly and list recommendations with rationale; stop after the report.
4. Only on an explicit ask: edit the right sub-file per Layout, `git add -N .` (before any flake build), then validate with `agent-nix-rebuild build` (plus the slice diff for structural moves); report the diff, not the full transcript.
5. Report: what changed, what's verified, what remains.

## Project context (AGENTS.md) injection

Project context files are injected from the session's **working directory**, not from `$HERMES_HOME`. The hermes module's `documents` install lands in the mutable workspace (`~/.hermes/workspace/AGENTS.md`) and only reaches sessions whose cwd is that workspace; a repo-root `AGENTS.md` reaches sessions started in the repo. The two copies are independent files: editing one and rebuilding diverges them, and each session sees whichever its cwd matches.

## External memory-provider verification (e.g. openviking)

When asked to check/test a self-hosted memory provider wired in the nix config:

1. Check the container: `systemctl status docker-<name> --no-pager` / `docker ps` — OCI containers on this box run under Docker (podman is not installed); healthy = `/v1/health`-equivalent returns 200.
2. Check the plugin symlink `~/.hermes/plugins/<name>` resolves, and `hermes memory status` shows the provider active + plugin available.
3. `.env`: confirm `OPENVIKING_ENDPOINT` (or the equivalent) is present — the plugin's availability gate is env-only, no network.
4. End-to-end test: submit one clearly-labeled throwaway memory via `viking_remember`, wait ~20s, then inspect the archive (`~/.openviking/data/viking/default/user/default/sessions/<session_id>/history/archive_001/memory_diff.json`) and the task record (`_system/tasks/default/<task_id>.json`) — a completed task with `llm_token_usage` recorded and no errors is the pass signal, even if the diff is empty.

Pitfalls:

- **Zero memories extracted is NOT a failure.** The extractor deliberately skips test/non-fact content — a 0-add/0-update diff with a completed task is the correct outcome. Do not treat empty capture as a broken pipeline, and do not plant a real memory to force recall.
- **Empty `viking_search` is consistent with an empty store.** Vectors exist only for extracted memories; workspace scaffold files (e.g. `soul.md`) are not embedded. Don't chase empty recall with synthetic facts — report "verified capture, recall has nothing to find" honestly and let the user decide.
- A throwaway test session is left in the server's data store (it must not be deleted by hand — the server owns that directory). Report its id and let the user say the word.

## Memory maintenance

Hermes keeps two memory stores with different shapes — audit both, do not assume a single file:

- **Personal notes** (`memory` target) → `~/.hermes/memories/MEMORY.md`. This is what is injected as "MEMORY (your personal notes)" at the start of a session.
- **User profile** (`user` target) → not a `USER.md` file on disk. It is empty unless populated and is managed by the memory tool; when empty nothing is injected as a user-profile block. Confirm it is empty by checking `~/.hermes/memories/` (only `MEMORY.md` holds notes) and that no user-profile content appears in session context — do not search for or assume a `USER.md` exists.

Procedure:

1. Read the injected memory at session start to see the current entries and which target each belongs to.
2. Before removing an entry marked "(fixed)" or "(resolved)", verify the fix is actually present in the live config or source (grep the repo for the setting). A resolved issue now documented in the repo with a comment is redundant in memory — confirm presence, then remove.
3. Condense by patching short, distinctive fragments as `old_text` rather than whole entries; a long full-string patch can report a misleading "no-op" when it actually differs, while a small unique anchor matches reliably.
4. Confirm with the user before removing any entry whose relevance you are unsure about — never guess.

## Compaction & context engines

- Built-in compressor: actual token usage from API responses; triggers at `threshold%` of the context window (default 0.50) — **raise-only floor 0.75 for windows below 512K** (e.g. local 256K servers), so sub-512K sessions effectively compress at 0.75. Protected head = system prompt + first 3 non-system messages; protected tail = last 20 messages (~10 turns); middle turns summarized by the auxiliary compression model (auto-resolves to the main provider/model = same model on a local endpoint); summary output capped at 12K tokens; post-compression tail budget = `target_ratio` (0.20) × threshold × context_length; timeout floors at 300s for reasoning models.
- Worth considering (defaults are fine): `proactive_prune_tokens: 48000` (deterministic no-LLM prune of old tool results), `idle_compact_after_seconds` (compact stale sessions before first reply), `min_tail_user_messages` (default 1), `max_attempts` (default 3, cap 10).
- Do NOT enable `checkpoint_required` without a memory provider implementing the pre-compress checkpoint contract (API v2) — otherwise compaction blocks with `BLOCKED_MISSING_PREREQUISITE`.
- Context engines: standalone slot via `plugins/context_engine/<name>/`, activated only by an explicit `context.engine: <name>`; the default `compressor` ships in-repo. Community engines (all with real install/privacy surface — read the listing disclosure first): `lcm-x` (lossless SQLite `lcm.db` + DAG of summaries + 16 `lcm_*` search/expand tools; summaries use the configured model; raw text plaintext at rest, sender IDs recorded by default, `lcm-large-outputs` plaintext files; local semantic recall via fastembed companion is opt-in), `cmi` (zero-LLM digests, originals byte-exact, no network/deps, small bounded state files), `hermes-vcc`/`hermes-vcc-engine` (regex, zero-token, no network), `tameru` (deterministic extractive, excerpts + distinct errors, no LLM calls), `trove` (fork; same shape, plaintext stored, redaction off by default), `breadcrumbs`/`chronicle` (heavier; git mirrors/XOR obfuscation; embeddings).
- Rule for this user's local single-user setup: deterministic zero-LLM engines are the quietest; lossless engines trade storage/privacy surface for true losslessness. Don't install any engine without the user's explicit go-ahead.

## Background & references

- `references/migrate-hermes-package.md` — recipe for swapping the upstream hermes-agent nix package for the lean `nix-hermes` wrapper (input, module, package, verify).
- `references/compaction-and-context-engines.md` — topical depth on compaction mechanics, knobs, context-engine catalog disclosures, and the runtime-resolution technique.
