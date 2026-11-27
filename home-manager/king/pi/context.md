# Machine

- `king`: NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM ("radiance") at 127.0.0.1:8000 — see ~/nix-config/hosts/king/ai/radiance.

# nix-config repo (~/nix-config)

- Personal flake monorepo: hosts/king = system, home-manager/king = user, modules/ + overlays/ shared.
- Secrets via ragenix (identical to agenix syntactically): read from /run/agenix/, never commit values.
- Rebuilds: `sudo /etc/pi-rebuild <test|build|dry-build|dry-activate>` (passwordless via its own sudoers rule; switch/boot are human-only via ./rebuild.fish) — ask before using.

# Working agreements

- Be concise; token efficiency matters. Don't ask what the repo or environment already answers.
- Always confirm before sudo, rebuilds, or other system-wide changes.
- Commits: descriptive one-line messages, no body.

# Extensions

- pi-memory (memory_*): persist durable facts/preferences. pi-subagents: parallel/isolated work.
- billion-context (compress/decompress): long-session context. context-mode (ctx_*): keep large output out of chat.
