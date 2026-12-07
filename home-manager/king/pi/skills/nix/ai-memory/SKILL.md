---
name: ai-memory
description: "Use when configuring or operating the ai-memory long-term memory server on king (hosts/king/ai/ai-memory.nix): its LLM settings (consolidation, the 'dream'/sleep-time pass), enabling background jobs, reading its rendered config, or forcing a memory job to run. Trigger signals: 'ai-memory config', 'ai-memory sleep settings', 'dream pass', 'dream run', 'memory consolidation', 'memory not consolidating', 'force ai-memory to run', 'ai-memory using the wrong model', 'ai-memory config.toml', 'unknown LLM task'."
---

# ai-memory

The long-term memory server for pi (and any agent on this box): one Rust
binary as a hardened systemd service, pinned via flake input
(`github:akitaonrails/ai-memory/v3.7.3` in `flake.nix`). NixOS module:
`hosts/king/ai/ai-memory.nix` (there is no top-level `ai/` directory).
pi reaches it through the vendored extension
`home-manager/king/pi/extensions/ai-memory-pi.ts`.

## Config surface

- `services.ai-memory.settings` is **freeform TOML passthrough**: typed
  options exist for common non-secret keys, but untyped keys (e.g. `dream`,
  `llm.dream`) pass straight through to the rendered `config.toml`. A typo'd
  key raises no option error — verify names against upstream source before
  writing them (see below).
- The rendered config is a store file passed via `--config` on ExecStart:
  find it with `systemctl cat ai-memory` (or eval the ExecStart attr — skill
  `nix-verify`) and `cat` it. It is not an editable file under
  `/var/lib/ai-memory`.
- Global LLM keys already point at radiance vLLM: `llm_provider =
  "openai-compat"`, `llm_model = "qwen"`, `llm_base_url =
  "http://127.0.0.1:8000/v1"`, `llm_api_key_file =
  "/run/agenix/radiance_api_key"`, plus `llm_compat_disable_thinking = true`.
- Per-task overrides live in `[llm.<task>]` tables (`provider`, `model`,
  `base_url`, `api_key_env`, extra headers). Valid task names are
  enumerated in upstream `LlmTask::from_config_key` (consolidation, rerank,
  auto_improve, bootstrap, lint, dream, …); an unknown name fails at load
  with `unknown LLM task llm.<name>`.

## "Sleep settings" = the dream pass

- The idle/sleep-time LLM job is the **dream pass** (upstream design docs
  §B2–B4): rewrites/merges cold page clusters with the LLM. OFF by default;
  it starts only when `[dream] enabled = true` AND a provider AND an
  embedder are configured.
- **No manual trigger exists** — no CLI subcommand, no MCP tool, no HTTP
  endpoint. `run_dream_pass` is only called from the in-process scheduler
  loop started under `serve`. (Other maintenance jobs DO have CLI
  subcommands, e.g. `forget_sweep` — dream does not.)
- The scheduler runs only when both gates pass: the box has been quiet for
  `idle_window_secs` (default 300 s; a shared client-activity clock bumped by
  MCP calls measures it, and returning activity cancels an in-flight run)
  AND the project has ≥ `min_cold_pages` (default 2) cold pages.
- `DreamSettings` fields (all `0`/unset ⇒ conservative defaults):
  `enabled`, `interval_secs` (consideration cadence), `idle_window_secs`,
  `min_pts`, `max_eps`, `max_clusters_per_run` (default 8),
  `min_cold_pages` (default 2).
- To force a first run: temporarily lower `idle_window_secs` (and
  `min_cold_pages` if needed) in `hosts/king/ai/ai-memory.nix`, rebuild +
  restart `ai-memory`, wait one quiet window, then revert. There is no
  one-shot command.

## Reading upstream source (pinned)

Verify schemas against the pinned source instead of guessing:

```
cd $(nix eval --raw --impure --expr '(builtins.getFlake "github:akitaonrails/ai-memory/v3.7.3").packages.x86_64-linux.default.src')
```

Key files: `crates/ai-memory-cli/src/config.rs` (schema),
`crates/ai-memory-consolidate/src/dream.rs` (dream behavior/defaults),
`crates/ai-memory-cli/src/commands/serve.rs` (scheduler),
`nix/settings-options.nix` (typed NixOS options). Same procedure as skill
`nix-config` "Inspecting a pinned flake input's source".

## Verification

1. `nix eval --json --impure --expr 'let f = builtins.getFlake "/home/zachary/nix-config"; in f.nixosConfigurations.king.config.services.ai-memory.settings'` — one bundled expr; `nix eval` takes only one positional attr.
2. `/run/wrappers/bin/sudo /etc/agent-nix-rebuild dry-activate` (skill `nix-verify`).
3. `cat` the new `…-ai-memory-config.toml` store path from the service's
   ExecStart to confirm the rendered keys.
4. Live service check: `systemctl is-active ai-memory`; the MCP/HTTP server
   attaches at session start, so a running pi session needs a restart to see
   server-side changes.