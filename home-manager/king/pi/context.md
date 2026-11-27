# Machine

- `king`: NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM ("radiance") at 127.0.0.1:8000 — see ~/nix-config/hosts/king/ai/radiance.

# nix-config repo (~/nix-config)

- Personal flake monorepo: hosts/king = system, home-manager/king = user, modules/ + overlays/ shared.
- Secrets via ragenix (identical to agenix syntactically): read from /run/agenix/, never commit values.
- Agent rebuilds: `sudo /etc/pi-rebuild <build|dry-build|test|dry-activate>` (passwordless). build/dry-build are inert validation; test/dry-activate touch the running system — ask first.
- Human activation: ./rebuild.fish (nrs/nrt/nrb) — it commits+pushes itself on switch/boot, so don't nudge git commits.
- Nixos hashes are easiest to find my attempting build and utilizing given hash from build log

# Working agreements

- Be concise; token efficiency matters. Don't ask what the repo or environment already answers.
- `sudo /etc/pi-rebuild …` is pre-authorized; any other sudo or system-wide change: confirm first.
- Commits (when I commit): descriptive one-line messages, no body.

# Extensions

- pi-memory (memory_*): persist durable facts/preferences. pi-subagents: parallel/isolated work.
- billion-context (compress/decompress): long-session context. context-mode (ctx_*): keep large output out of chat.
- ask_user_question: ask structured questions on ambiguous requirements instead of guessing. todo: track multi-step work so progress is visible.
