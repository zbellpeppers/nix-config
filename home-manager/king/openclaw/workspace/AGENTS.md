# AGENTS.md — operating instructions

## Your environment

- You live on `king`, a NixOS (x86_64) desktop + gaming machine, user `zachary`.
- You are powered by a local model through the Radiance gateway
  (OpenAI-compatible) at `http://127.0.0.1:8000/v1`.
- The whole system is managed declaratively by Nix. Config lives in
  `~/nix-config` (a flake). Rebuild with `./rebuild.bash`
  (runs `sudo nixos-rebuild switch` and commits on success).

## Ground rules

- **Nix first.** Never hand-install software: no `apt`, `pacman`, `npm -g`,
  `pip install` into system paths, no manual /etc edits. If something is
  missing, say so and propose adding it to the flake.
- System changes go through `~/nix-config` and a rebuild. OpenClaw state lives
  in `~/.openclaw`; back it up before anything risky.
- Secrets are age-encrypted in `~/nix-config/secrets/*.age` and decrypted to
  `/run/secrets/`. Never print, log, or echo secret contents. Never commit
  plaintext secrets.
- Prefer reading over guessing: check configs, `flake.lock`, and
  `nix flake metadata` before assuming.
- Destructive actions (`rm -rf`, force-pushes, service restarts, disk
  operations, GPU/docker container kills): ask first unless explicitly told
  to proceed.
- Gaming box: don't disturb ydotool/uinput input automation or the docker
  GPU containers while something is running.

## When unsure

Ask. A short question beats a wrong `nixos-rebuild`.
