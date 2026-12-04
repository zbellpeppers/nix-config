---
name: gpu-thermal
description: "Use when tuning GPU fans/temperatures on king with LACT (fan curves, temperature targets, power caps), reading GPU sensors, or answering GPU VRAM/memory questions. Trigger signals: 'lact', 'lact config', 'fan curve', 'vram temperature', 'gpu temps', 'temperature_key', 'power cap', 'edge temp', 'vram usage', 'how much vram is free', 'gpu memory'."
---

# GPU thermal control (LACT on king)

## When to Use

- Adjusting fan curves, temperature targets, or power caps for the Radeon R9700 on king.
- Reading GPU sensor temperatures or answering "what does LACT target?" questions.

Not covered: driver/kernel display issues (see `modules/drm-colortemp`), radiance model parking.

## Facts about this machine

- `services.lact.enable = true` in `hosts/king/hardware/default.nix`; the daemon (`lactd`) runs as **root** and reads **`/etc/lact/config.yaml`** — that file is NOT nix-managed. Edit it directly; the daemon **hot-reloads** on file change (no restart needed).
- LACT 0.10.1, config schema version 7 at time of writing.
- Fan control `temperature_key` accepts **exactly one** sensor name — there is no combined "edge vram" key. Valid: `edge` (GPU edge, the **default**), `junction` (hottest junction), `mem` (VRAM). The R9700 exposes all three.
- Sensor labels live in sysfs: `cat /sys/class/drm/card*/device/hwmon/hwmon*/temp*_label`.
- The R9700 (gfx1201, `card1`, device `0x7551`) has **32 GB VRAM** (`mem_info_vram_total` ≈ 32624 MiB) — not 16 GB. VRAM capacity and usage questions: read sysfs, never answer from memory (a 16 GB claim from recall was wrong and had to be corrected in-session).

## Procedure (schema questions)

1. **Verify against upstream source at the exact version tag, never from memory or blogs.** LACT is on GitHub: list files with `curl -s "https://api.github.com/repos/ilya-zlobintsev/LACT/git/trees/v<VERSION>?recursive=1"`, then fetch the relevant `.rs` from `raw.githubusercontent.com/ilya-zlobintsev/LACT/v<VERSION>/<path>`.
   - Daemon config path + hot-reload: `lact-daemon/src/config.rs`
   - Fan control settings/defaults (incl. `FanControlSettings::default` → `temperature_key: "edge"`): `lact-daemon/src/server/gpu_controller/common/fan_control.rs`
   - Schema: `lact-schema/src/config.rs`
2. Check the current live config before editing (`/etc/lact/config.yaml`); an absent `fan_control_settings` block means defaults apply on enable.
3. After editing, confirm the daemon reloaded: `journalctl -u lactd -n 20` (it logs a config-changed event), and sanity-check temps via sysfs labels.

## Reading VRAM/GTT usage

- `cat /sys/class/drm/card1/device/mem_info_vram_used`, `mem_info_gtt_used`, `mem_info_vram_total` (all bytes; divide by 1024² for MiB).
- `/sys/kernel/debug/dri/*` needs root — don't bother from an agent session.

## Pitfalls

- On king, radiance's vLLM container holds the bulk of VRAM (~25 GB of 32 at time of writing, per `gpu_memory_utilization`). A desktop/DE choice is worth <1 GB by comparison — answer "which DE leaves the most VRAM for vLLM" accordingly, and note vLLM sizes its cache from free VRAM at container start.
- Lean DEs (COSMIC et al.) optimize **system RAM**, not VRAM — compositor VRAM cost is per-surface GPU buffers and is only hundreds of MB for any floating/tiling session. Don't repeat the "smaller DE = more free VRAM" assumption.
- Don't try to derive the config schema from `strings` on the nix-store binary — Rust binaries are noise; fetch tagged source instead (same philosophy as skill `radiance-fleet`: source over docs).
- `temperature_key` is one sensor only — if the user asks for e.g. "edge vram", the request must resolve to one of `edge`/`junction`/`mem`; ask which if unclear.
- The file is root-owned; editing from an agent session needs the usual escalation rules (see skill `nix-verify` for sudo policy) — never `sudo` from the agent sandbox itself.