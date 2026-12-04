---
name: radiance-fleet
description: "Use when editing the radiance fleet YAML on king or answering radiance container/conversion questions (rad-convert, --reuse, drafters, checkpoint patches). Trigger signals: 'rad_fleet.yaml', 'rad-convert', '--reuse', 'does the container need a checkpoint patch', 'drafter'."
---

# Radiance fleet config (king)

## When to Use

- Editing `rad_fleet.yaml` (models, defaults, scheduler, parking/eviction) for the local radiance fleet.
- Debugging a radiance config validation error from the running service.
- Reasoning about container conversion (`rad-convert`, recipes, drafters, `--reuse`).

The fleet file is `~/nix-config/hosts/king/ai/radiance/rad_fleet.yaml`, bind-mounted read-only into the docker container `radiance` at `/etc/radiance/rad_fleet.yaml` (see `hosts/king/ai/default.nix`). Edits to the repo file are visible to the running container immediately; the live service only picks them up on reload.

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
- `rad-convert --reuse` only changes **how target weights are produced** (copied from an existing container instead of converted from HuggingFace; just the drafter's weights get written). It does **not** skip container-recognition requirements: arch remaps live in `meta_from_config_json()` — the container-format loader — which both `rad-convert --reuse` and `rad serve` hit. So a checkpoint/arch patch (e.g. `qwen4moe` → `qwen4exp`) is still required with reuse. "Reusing the container" never removes the need for loader-side patches.
