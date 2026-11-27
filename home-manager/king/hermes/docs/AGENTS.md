# Machine

- `king`: NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM ("radiance") at 127.0.0.1:8000 — see ~/nix-config/hosts/king/ai/radiance.

# nix-config repo (~/nix-config)

- Personal flake monorepo: hosts/king = system, home-manager/king = user, modules/ + overlays/ shared.
- Secrets via ragenix (identical to agenix syntactically): read from /run/agenix/, never commit values.
- Agent rebuilds: `sudo /etc/pi-rebuild <build|dry-build|test|dry-activate>` (passwordless). build/dry-build are inert validation; test/dry-activate touch the running system — ask first.
- Human activation: ./rebuild.fish (nrs/nrt/nrb) — it commits+pushes itself on switch/boot, so don't nudge git commits.

# Hermes on this box

- Managed by Home Manager: home-manager/king/hermes/default.nix (services.hermes-agent + programs.hermes-agent). Nix owns config.yaml; the runtime refuses `hermes config set` (managed mode) — change the Nix file and rebuild instead.
- Model: radiance/qwen via the local vLLM endpoint; the key comes from the ragenix secret at /run/agenix/radiance_api_env.
- This file is copied into the workspace on every activation. Edit the source in nix-config, not this copy — local edits here are overwritten on the next rebuild.

# Working agreements

- Be concise; token efficiency matters. Don't ask what the repo or environment already answers.
- `sudo /etc/pi-rebuild …` is pre-authorized; any other sudo or system-wide change: confirm first.
- Commits (when I commit): descriptive one-line messages, no body.
