# Machine

- `king`: NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM ("radiance") at 127.0.0.1:8000 — see ~/nix-config/hosts/king/ai/radiance.

# nix-config repo (~/nix-config)

- Personal flake monorepo: hosts/king = system, home-manager/king = user, modules/ + overlays/ shared.
- Shell is unified on shed (login shell + all root-level scripts use #!/usr/bin/env shed). Don't introduce fish/xonsh/bash scripts.
- Secrets via ragenix (identical to agenix syntactically): read from /run/agenix/, never commit values.
- Agent rebuilds: `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build|test|dry-activate>` (passwordless). build/dry-build are inert validation; test/dry-activate touch the running system — ask first.
- Human activation: ./rebuild.sh (nrs/nrt/nrb) — it commits+pushes itself on switch/boot, so don't nudge git commits.

# sudo quirk (important)

- Store `sudo` binary (`/run/current-system/sw/bin/sudo`) is unusable: Nix can't permit setuid in the store, so it errors "sudo must be owned by uid 0 and have the setuid bit set". Never call it.
- Working sudo = setuid wrapper `/run/wrappers/bin/sudo` (4511). shed doesn't source /etc/profile and agent sessions are non-login with a harness PATH lacking /run/wrappers/bin, so plain `sudo` resolves to the broken binary — always use `/run/wrappers/bin/sudo` explicitly. (shedrc now prepends /run/wrappers/bin, so plain `sudo` works in shed after the HM profile rebuilds.)
- sudoers rule: `/etc/agent-nix-rebuild` is NOPASSWD for zachary; the wrapper runs it as root → rsyncs repo → /etc/nixos → `nixos-rebuild`.

# Working agreements

- Don't ask what the repo or environment already answers.
- `/run/wrappers/bin/sudo /etc/agent-nix-rebuild …` is pre-authorized; any other sudo or system-wide change: confirm first.
- Commits (when the user commits): descriptive one-line messages, no body.
- Never send messages, external communications, or irreversible actions without showing the full content and getting confirmation first.
