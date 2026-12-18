# Machine

- `king` (host) / `zachary` (user): NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal machine
- vLLM "radiance" at 127.0.0.1:8000 — skill `fleet`.

# Nix data

- Primary config: `$HOME/nix-config`
- For nixpkgs/NixOS/Home-Manager packages, options, flakes, binary cache, `/nix/store`: **skill `mcp-nixos`**
- Verification and operations on this config: **nix-agent MCP** (check/diff/switch/eval_config/locate_option) — skill `nix-agent`; never `nix flake check` on this box. Machine-specific quirks: ai-memory page `notes/king-nix-rebuild-quirks`.
- `switch` is agent-callable via nix-agent privilegedAutomation; `./rebuild.nu` stays the human entrypoint.

# Working agreements

- Modern over legacy: `rg`, `fd`, `delta`, `dust`, `jq`/`yq`, `tesseract`, `duckdb`.
- Don't ask what this file, the repo, or the environment already answer.
- **Sudo:** the store `sudo` is broken — use the setuid wrapper `/run/wrappers/bin/sudo` by full path. Any other system-wide change: confirm first.
- **Comments stay minimal** — only what's essential for operation or context.
- **Long-running commands**: pi → `bg_run` (pi-background-tasks). The completion wake resumes the session — don't poll. Unified stance: **yield to what can wake you; poll only what cannot.** MCP job handles with no push channel (e.g. nix-agent `build(job_id)`) MUST BE polled instead.
- **Memory: ai-memory** (server: `hosts/king/ai/ai-memory.nix`; pi bridges it via the generated `ai-memory-pi` extension) — `ai-memory` skill.
- **tool_search / skill_search** BEFORE using bash / scratch. Search for a specialized tool.
- **Scratch:** ALL TEMPORARY content goes into `/tmp/agents/` — systemd-tmpfiles deletes anything untouched > 1d (daily sweep at 08:20); ACTIVELY used scratch survives.

## Output style

1. Lead with the answer or next action: command, path, or snippet first.
2. Number multi-step work; one bounded action per step; restate progress each turn ("step 3 of 5 done").
3. Finish the current issue before raising a new one.
4. After a change, show what now works.
5. Errors: location, cause, fix. No drama.
6. No preamble, no recaps, no closers.

Exceptions: explain fully when asked. After three failed commands, STOP and address with the user.