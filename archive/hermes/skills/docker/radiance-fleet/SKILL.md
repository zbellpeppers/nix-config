---
name: radiance-fleet
description: Use when editing the radiance fleet YAML on king.
---

# Radiance fleet config (king)

## When to Use

- Editing `rad_fleet.yaml` (server, memory, scheduler, models) for the local radiance fleet.
- Debugging a radiance config validation error from the running service.

The live config is `~/nix-config/hosts/king/ai/radiance/rad_fleet.yaml` (multi-model: qwen + qwen3-embed; defaults:/ttl/park syntax), bind-mounted read-only into the docker container `radiance` at `/etc/radiance/rad_fleet.yaml` (see `hosts/king/ai/default.nix`) — wired live by 0756704 after the single-model experiment (9e0097f) was reverted. `radiance.yaml` sits beside it as an **unmounted** single-model draft. Edits to the repo file are visible to the running container immediately; the live service only picks them up on reload.

## Workflow

1. **Verify schema against source, not docs.** The repo docs (`docs/*.md`) lag the code. A parser error names the failing YAML path; the authoritative schema is `core/fleet/config.cpp` (`k*Keys[]` arrays, reader functions) and `core/fleet/config.h` (struct defaults). When docs and the running binary disagree, shallow-clone the repo into the scratch dir and grep it — do not guess from docs.
2. **Edit the repo file.** `defaults:` keys apply to every model; a model's own keys override them (defaults are the base layer).
3. **Validate before calling it done:**
   ```
   docker exec radiance radiance --config /etc/radiance/rad_fleet.yaml --check
   ```
   `--check` is read-only: it parses, prints the resolved models, serves nothing. Never report a config change as done until `--check` exits 0.
4. **Apply live only when asked.** Hot reload = `POST /admin/reload` on loopback (container runs `--network=host`, port 8000) or SIGHUP to the container. It drains in-flight requests of any evicted model — a live-service change, so do it only on direct instruction.

## Pitfalls

- The docs' scalar `park: ram|disk|unload` does not exist in source — `park:` is a mapping, and the scalar form fails with `<path>.park must be a mapping of keys`. Real keys and semantics: `references/fleet-config.md`.
- `/etc/radiance/radiance.yaml` does not exist in the container — only `rad_fleet.yaml` is mounted (the 9e0097f single-model switch was reverted by 0756704). Validate against `/etc/radiance/rad_fleet.yaml`.