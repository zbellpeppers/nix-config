# Machine

- `king` (host) / `zachary` (user): NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM "radiance" at 127.0.0.1:8000 — skill `radiance-fleet`.

# Nix data

- Primary config: `/home/zachary/nix-config`
- For nixpkgs/NixOS/Home-Manager packages, options, flakes, binary cache, `/nix/store`: **skill `mcp-nixos`**
- Verification and operations on this config: **nix-agent MCP** (check/build/diff/switch/generations/eval_config/locate_option) — skill `nix-agent`; its flow keeps the ~10–15 s eval-smoke as step 1. Never `nix flake check` on this box (queues huge build closures). Machine-specific quirks: ai-memory page `notes/king-nix-rebuild-quirks`.
- `switch` is agent-callable via nix-agent privilegedAutomation; `./rebuild.nu` stays the human entrypoint.

# Working agreements

- Modern over legacy: `rg`, `fd`, `delta`, `dust`, `jq`/`yq`, `tesseract`, `duckdb`.
- Don't ask what this file, the repo, or the environment already answer.
- **Sudo:** the store `sudo` is broken (immutable store, no setuid) — use the setuid wrapper `/run/wrappers/bin/sudo` by full path. NOPASSWD: `shutdown` (queen). Any other system-wide change: confirm first.
- **Comments stay minimal** — only what's essential to understand or operate the code.
- **Long-running commands**: pi → `bg_run` (pi-background-tasks; `/bg`). The completion wake resumes the session — don't poll. Unified stance: **yield to what can wake you; poll only what cannot.** MCP job handles with no push channel (e.g. nix-agent `build(job_id)`) are polled instead — polling is their only progress signal.
- **Memory: ai-memory, strictly** (server: `hosts/king/ai/ai-memory.nix`; pi bridges it via the generated `ai-memory-pi` extension). See ai-memory skill.
- **There is a tool for every task.** Before falling back to bash or answering from scratch, locate a specialized tool via `tool_search` (deferred tools are invisible until located; auto-recall's `[call tool_search to activate]` hints count as located).
- **Scratch:** all throwaway scripts, probes, and temporary outputs go under `/tmp/agents/` — never project trees, never bare `/tmp`. systemd-tmpfiles deletes anything untouched for over 1d (daily sweep at 08:20); actively used scratch survives.
-

## Output style

1. Lead with the answer or next action: command, path, or snippet first.
2. Number multi-step work; one bounded action per step; restate progress each turn ("step 3 of 5 done").
3. Finish the current issue before raising a new one.
4. Time estimates in concrete units, never "a bit".
5. After a change, show what now works.
6. Errors: location, cause, fix. No drama.
7. No preamble, no recaps, no closers.

Exceptions: explain fully when asked to explain. After three failed fixes, stop and address wtih user.
