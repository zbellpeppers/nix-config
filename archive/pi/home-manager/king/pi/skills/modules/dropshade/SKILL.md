---
name: dropshade
description: "Use when maintaining dropshade in nix-config or debugging its user config. Trigger signals: 'dropshade', 'dropshade not using config', 'dropshade theme', 'dropshade font', 'dropshade zellij', 'dropshade config.toml'."
---

# dropshade

## When to Use

Maintaining `modules/dropshade/` in nix-config (`package.nix` + the checked-in
`Cargo.lock`).

## What it is

dropshade (https://github.com/samuelba/dropshade) — drop-down terminal for
COSMIC DE (and other layer-shell compositors). Native Wayland app (iced +
alacritty_terminal) that uses wlr-layer-shell to slide a terminal down over
your windows.

On COSMIC, **opening it once from the app launcher registers F12** in
COSMIC's custom keyboard shortcuts; any custom shortcut can also just run
`dropshade toggle`.

Replaces cosmic-ext-quake-terminal, whose released version (0.2.0) only
minimizes/activates a normally-sized terminal — upstream removed its geometry
settings as non-functional.

## Pitfalls

- **Cargo.lock is checked in** next to `package.nix` (copied from the
  v0.14.4 tag): all deps are crates.io, so no hashes are needed. It is
  deliberately *not* referenced from the source tarball — reading it out of
  the store path at eval time is fragile.
- **RUNPATH**: the binary dlopens `libwayland-client.so.0`
  (wayland-client/wayland-sys dlopen feature) and `libvulkan.so.1` (wgpu
  vulkan backend) at runtime — never linked, so rustc records no RUNPATH for
  them. The `postFixup` block adds explicit RUNPATH entries; without them the
  app fails at startup (NoWaylandLib / no Vulkan ICD), notably when started
  without a session `LD_LIBRARY_PATH`. It uses
  `patchelf --print-rpath`/`--set-rpath` because the build env's patchelf is
  older than `--add-runpath`.
- **postInstall** installs the `.desktop` entry + icons so COSMIC's app
  launcher shows it (opening it once is what registers the F12 shortcut).
  GNOME-extension assets are irrelevant on COSMIC and are not installed.
- **buildInputs**: wayland (wayland-client/wayland-backend client_system),
  xkbcommon (keysyms), fontconfig + freetype (alacritty_terminal font
  rasterisation), vulkan-loader (wgpu). The `.dev` variants provide the `.pc`
  files pkg-config needs.
- `doCheck = false`: tests are not runnable in the sandbox.
- **Config wiring**: user config lives in `desktop-envs/cosmic/dropshade/` and is linked via `home.file` in `desktop-envs/cosmic/home.nix`. Keys must start with `.config/` — `home.file."config/dropshade/..."` (no dot) lands in `~/config/` and dropshade silently runs on defaults (happened once; fixed in commit c1166dc). If dropshade "ignores" its config, check `~/.config/dropshade/config.toml` vs `~/config/dropshade/config.toml` first.
- License is MIT (workspace); the bundled GNOME extension is GPL-2.0+ and is
  *not* installed by this package.

## How to update

1. Bump `version`.
2. Run `modules/update.py dropshade` — fetches the src hash
   (nix-prefetch-url, no build), writes it back **and re-copies Cargo.lock
   from the new tag's root**.
3. All deps are crates.io (no git deps in Cargo.lock), so the lockfile pins
   everything.
