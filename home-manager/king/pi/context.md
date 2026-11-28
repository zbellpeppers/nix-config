# Machine

- `king`: NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM ("radiance") at 127.0.0.1:8000 — see ~/nix-config/hosts/king/ai/radiance.

# nix-config repo (~/nix-config)

- Personal flake monorepo: hosts/king = system, home-manager/king = user, modules/ + overlays/ shared.
- Secrets via ragenix (identical to agenix syntactically): read from /run/agenix/, never commit values.
- Agent rebuilds: `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build|test|dry-activate>` (passwordless). build/dry-build are inert validation; test/dry-activate touch the running system — ask first.
- Human activation: ./rebuild.sh (nrs/nrt/nrb) — it commits+pushes itself on switch/boot, so don't nudge git commits.
- Nixos hashes are easiest to find my attempting build and utilizing given hash from build log

# sudo quirk (important)

- Store `sudo` binary (`/run/current-system/sw/bin/sudo`) is unusable: Nix can't permit setuid in the store, so it errors "sudo must be owned by uid 0 and have the setuid bit set". Never call it.
- Working sudo = setuid wrapper `/run/wrappers/bin/sudo` (4511). shed doesn't source /etc/profile and pi agent sessions are non-login with a harness PATH lacking /run/wrappers/bin, so plain `sudo` resolves to the broken binary — always use `/run/wrappers/bin/sudo` explicitly. (shedrc now prepends /run/wrappers/bin, so plain `sudo` works in shed after the HM profile rebuilds.)
- sudoers rule: `/etc/agent-nix-rebuild` is NOPASSWD for zachary; the wrapper runs it as root → rsyncs repo → /etc/nixos → `nixos-rebuild`.

# Working agreements

- Be concise; token efficiency matters. Don't ask what the repo or environment already answers.
- `/run/wrappers/bin/sudo /etc/agent-nix-rebuild …` is pre-authorized; any other sudo or system-wide change: confirm first.
- Commits (when I commit): descriptive one-line messages, no body.

# Extensions

- pi-hermes-memory (memory_*): persist durable facts/preferences. pi-subagents: parallel/isolated work.
- ponytail: lazy senior dev mode (ponytail skills).
- ask_user_question: ask structured questions on ambiguous requirements instead of guessing. todo: track multi-step work so progress is visible.
