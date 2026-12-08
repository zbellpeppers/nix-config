---
name: radiance-fleet
description: Use when editing the radiance fleet YAML on king.
---

# Radiance fleet config (king)

## When to Use

- Editing `radiance.yaml` (server, memory, scheduler, models) for the local radiance fleet.
- Debugging a radiance config validation error from the running service.

The config is `~/nix-config/hosts/king/ai/radiance/radiance.yaml`, bind-mounted read-only into the docker container `radiance` at `/etc/radiance/radiance.yaml` (see `hosts/king/ai/default.nix`). Edits to the repo file are visible to the running container immediately; the live service only picks them up on reload. The older multi-model fleet file `rad_fleet.yaml` (defaults:/ttl/park syntax) sits beside it in the repo but is **not mounted** since the single-model switch (commit 9e0097f) — reference only.

## Workflow

1. **Verify schema against source, not docs.** The repo docs (`docs/*.md`) lag the code. A parser error names the failing YAML path; the authoritative schema is `core/fleet/config.cpp` (`k*Keys[]` arrays, reader functions) and `core/fleet/config.h` (struct defaults). When docs and the running binary disagree, shallow-clone the repo into the scratch dir and grep it — do not guess from docs.
2. **Edit the repo file.** `defaults:` keys apply to every model; a model's own keys override them (defaults are the base layer).
3. **Validate before calling it done:**
   ```
   docker exec radiance radiance --config /etc/radiance/radiance.yaml --check
   ```
   `--check` is read-only: it parses, prints the resolved models, serves nothing. Never report a config change as done until `--check` exits 0.
4. **Apply live only when asked.** Hot reload = `POST /admin/reload` on loopback (container runs `--network=host`, port 8000) or SIGHUP to the container. It drains in-flight requests of any evicted model — a live-service change, so do it only on direct instruction.

## Pitfalls

- The docs' scalar `park: ram|disk|unload` does not exist in source — `park:` is a mapping, and the scalar form fails with `<path>.park must be a mapping of keys`. Real keys and semantics: `references/fleet-config.md`.
- `--check` against `/etc/radiance/rad_fleet.yaml` fails with `No such file or directory` — that file is no longer mounted (single-model switch, commit 9e0097f). Validate against `/etc/radiance/radiance.yaml`.