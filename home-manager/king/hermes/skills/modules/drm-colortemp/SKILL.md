---
name: drm-colortemp
description: "Use when maintaining drm-colortemp in nix-config."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [nix, nix-config, wayland]
    related_skills: [nix-config]
---

# drm-colortemp

## When to Use

Maintaining `modules/drm-colortemp/` in nix-config — the NixOS module
(`default.nix`) and the package derivation (`drm-colortemp.nix`).

## What it is / why it exists

drm-colortemp (https://github.com/jjo/drm-colortemp) — DRM color temperature
for COSMIC DE, as a system service.

Workaround for COSMIC not implementing wlr-gamma-control-unstable-v1: the
daemon watches for VT switches (when the compositor briefly releases DRM
master) and re-applies the gamma LUT, so the temperature persists across
Wayland sessions.

We only use it to pin a **fixed** warm temperature: `DAY_TEMP` and
`NIGHT_TEMP` are both set to `services.drm-colortemp.temperature`, so the
daemon's day/night scheduling is a no-op.

## Pitfalls

- The rendered `/etc/default/drm-colortemp.conf` is written via
  `environment.etc` — **edit the options, not the file**. The daemon watches
  the directory with inotify, so `nixos-rebuild switch` applies changes live.
- The systemd unit mirrors upstream `scripts/drm-colortemp.service`, including
  the hardening. `DeviceAllow=char-drm` covers every `/dev/dri/*` (including
  future `renderD*`); the `tty0`/`console` read access is required for
  `VT_GETSTATE` (active VT detection).
- The crate is named `drm-colortemp-rs`; upstream packaging renames the
  binary to `drm-colortemp`, which `installPhase` mirrors.
- `doCheck = false`: the unit tests touch the `nix` user/process APIs, so
  they can't run in the sandbox. The install check (`--help`) still
  exercises the binary.
- Manual one-shot usage: `sudo drm-colortemp -d /dev/dri/card1 -t 2000`.

## How to update

1. Bump `version` in `drm-colortemp.nix`.
2. Run `modules/drm-colortemp/update-hashes.xsh` — fetches the src hash
   (nix-prefetch-url, no build) and writes it back.
3. Dependencies are pinned via `cargoLock` (Cargo.lock ships in the source
   tarball), so only the src hash changes on an update.
