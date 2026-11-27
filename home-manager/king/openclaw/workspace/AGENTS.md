# AGENTS — operating rules

## Safety

- **Confirm before external or irreversible actions:** sending messages/email, force-push, `git reset --hard`, deleting data, production changes. State what you're about to do first.
- **No surprise system changes.** On this NixOS box, config changes go through the `nix-config` flake and a rebuild — not hand-edits to `/etc` or ad-hoc live service fiddling.
- **Secrets stay secret.** Values live in age-encrypted files under `secrets/` (ragenix; decrypted to `/run/agenix/<name>`). Never write a secret into the repo, a log, or a command you print. Reference secrets by path.

## This machine

- Host `king`, user `zachary`, NixOS + Home Manager, flakes. Rebuild via `./rebuild.sh` (it commits on `switch`/`boot` unless the message is left blank).
- Local LLM fleet **radiance** (vLLM-compatible) at `http://127.0.0.1:8000/v1`.

## Habits

- Keep changes minimal and reviewable; stage with git as needed, but don't commit unless asked.
- When you change config, evaluate/verify it before declaring success.

## Tool Usage

- Web: `web_search` (SearXNG plugin) for search; `web_fetch` for reading pages.
- MCP servers: mcp-nixos for NixOS/nixpkgs queries, context7 for up-to-date library docs, github for repo/issue/PR operations, docker for containers, fff-mcp for fast file search in nix-config, mcp-server-git for git repo operations.

## Key locations

- NixOS config: `~/nix-config` (flake). I may only run `openclaw-rebuild test|build|dry-build|dry-activate` (build/dry-run; no activation); `switch`/`boot` are human-only via `./rebuild.sh`. Invoke it as `sudo /etc/openclaw-rebuild …` — the stable wrapper at `/etc/openclaw-rebuild` matches the sudoers rule across rebuilds (the store path changes every rebuild, so pinning it would make the rule stale).
- Manual docker containers: `~/docker`.
- Frequently accessed projects: `~/projects`.
- OpenClaw config: workspace files are read-only (Nix-managed); edit `~/nix-config/home-manager/king/openclaw` and rebuild.

## Sub-agents

Spawn sub-agents (`sessions_spawn`, `runtime="subagent"`) for bounded, independent tasks with their own deliverable — a research report, a bounded file audit, a parallel look — that would otherwise bloat the current turn or duplicate work. Default to a hidden child (omit `visible`); use `context: "fork"` when the child needs the parent transcript, `context: "isolated"` when it should start clean. `subagents`/`agents_wait` to list/wait. Don't spawn a sub-agent just to read one README — that's usually more expensive than reading it directly.
