---
name: oxwm
description: "Use when editing the oxwm desktop config on king (desktop-envs/oxwm/): Lua config.lua, bar blocks (ram/datetime/shell/static/battery/systray), adding a custom status-bar metric (VRAM/GPU/temp), keybinds, autostart placement rules, oxwm --validate. Trigger signals: 'oxwm', 'add a bar block', 'vram block', 'shell block', 'oxwm --validate', 'config valid', 'bar block', 'oxwm reload', 'Super+Shift+R', 'mem_info_vram'."
---

# oxwm (king)

X11 window manager (`tonybanters/oxwm`, tag-pinned upstream flake
input `oxwm` in `flake.nix` — v0.14.0, ahead of nixpkgs 0.13.0; the
windowManager module itself stays nixpkgs'). Config is raw Lua. Files:

- `desktop-envs/oxwm/config.lua` — the Lua config (Mod4, bar, keybinds).
  Deployed via `xdg.configFile."oxwm/config.lua"`; loads the autostart
  list from `autostart.lua` via `dofile` under
  `$XDG_CONFIG_HOME/oxwm/` (falls back to `$HOME/.config/oxwm/`).
- `desktop-envs/oxwm/autostart.lua` — autostart commands (one string per
  entry, run in order at login). `home/oxwm.nix`'s `validatedConfig`
  must stage this file next to `config.lua` before `oxwm --validate`,
  or validation fails on the `dofile`.
- `desktop-envs/oxwm/home/` — HM side (imports in `default.nix`): alacritty, btop/rofi/thunar,
  picom, dunst, helpers (`volume-osd`, `screenshot`, `vram-usage`), and
  the build-time `oxwm --validate` gate.
- `desktop-envs/oxwm/host.nix` — system side: `services.xserver.windowManager.oxwm`
  + greetd + tuigreet (TUI; user menu pinned to uid 1000 = zachary only).
- `desktop-envs/oxwm/Cheatsheet.md` — keybind cheatsheet; keep in sync
  with config.lua changes.

Selection: `hosts/default.nix` has `desktop = "oxwm"`; host.nix/home/
are inert while `desktop = "plasma"`.

## When to Use

Any edit to `desktop-envs/oxwm/`, a new bar block, a new keybind/rule,
or a broken oxwm session. Rebuild/switch via nix-agent (skill `nix-agent`,
mode `nixos` — HM is integrated).

## Procedure

1. **Bar blocks**: `oxwm.bar.block.*` constructors, assembled in order
   into `oxwm.bar.set_blocks(blocks)` — array order IS display order;
   separate blocks with the `sep()` helper. Available constructors
   (0.13): `ram`, `datetime`, `shell`, `static`, `battery`, `systray`.
   There is **no native GPU/VRAM block** — use `shell` for custom metrics.
2. **Shell block semantics** (verified against upstream
   `src/bar/blocks/shell.zig`): runs `/bin/sh -c command`, trims trailing
   `\n`/`\r` from stdout, substitutes it into the first `{}` of `format`.
   The command's stdout IS the value — print exactly `used/total GB`.
   API reference lives in the installed package:
   `$out/share/oxwm/oxwm.lua` (the `---@meta` file); upstream source is
   `github.com/tonybanters/oxwm` at the tag pinned in nixpkgs
   `pkgs/by-name/ox/oxwm/package.nix`.
3. **Custom metric helper**: `pkgs.writeShellScriptBin` in `home/helpers/*.nix`,
   added to `home.packages` — it lands in
   `/etc/profiles/per-user/zachary/bin/<name>`. Reference it by absolute
   path in the Lua command (see Pitfalls).
4. **VRAM source**: amdgpu sysfs, no extra deps:
   `/sys/class/drm/card*/device/mem_info_vram_{used,total}` (bytes).
   king has TWO cards — `card0` is a 512 MiB stub (device 0x164e) and
   `card1` is the R9700 (0x7551, 31.9 GiB). Pick the card with the
   largest `mem_info_vram_total`; never hardcode `card1`. Print GB as
   `bytes / 1073741824`, one decimal, to match the `ram` block.
5. **Validate before switching**: `oxwm --validate` needs
   `XDG_CONFIG_HOME=<dir>` where `<dir>/oxwm/config.lua` exists (it
   looks under `$XDG_CONFIG_HOME/oxwm/`). The HM build already runs
   this at build time (`validatedConfig` runCommand in `home/oxwm.nix` and
   fails the build on a Lua error — so a green switch implies a valid
   config, but validate standalone first for fast feedback.
6. **Apply**: nix-agent `diff()` then `switch()` (default, mode
   `nixos`). Then reload the running WM with **Super+Shift+R** — it
   reloads config.lua but does NOT re-run autostart; new autostart
   entries need a re-login. New helper scripts only exist after the
   switch.

## Pitfalls

- **No PATH in bar commands.** oxwm's `/bin/sh` inherits no PATH from
  the greetd/tuigreet X11 session — bare `vram-usage` fails. Always use the
  absolute `/etc/profiles/per-user/zachary/bin/...` path (same rule as
  the `volume-osd` keybinds in config.lua).
- **Lua `\u` escapes need braces**: `\u{XXXX}` only. `\uf11b` is a
  syntax error. Use literal Nerd Font glyphs in format strings, as the
  existing datetime/ram blocks do.
- **Agent shells have no `DISPLAY`/`XAUTHORITY`.** X11 GUI tools
  (rofi, xclip) launched from an agent bash fail with "Can't open
  display" / "Authorization required"; recover both from
  `/proc/$(pgrep -x oxwm)/environ` (`DISPLAY=:0`, `XAUTHORITY=/tmp/xauth_*`).
  Rofi exit 1 means the user hit Esc, not a failure.
- **Systray is legacy XEmbed only** (`_NET_SYSTEM_TRAY_S{d}` in
  `src/bar/systray.zig`, no D-Bus). StatusNotifierItem apps (ksni-based,
  e.g. nixos-update-notifier) never appear; they need an SNI→XEmbed
  bridge such as `snixembed` (nixpkgs) run before them. nm-applet /
  blueman-applet show because they fall back to XEmbed.
- **No default keybinds when a config file exists**, and autostart is
  global — placement is via `oxwm.rule.add` (class/instance/title →
  tag/monitor). Check `Cheatsheet.md` for what is actually bound.
- **nix-agent switch can time out client-side (60 s) while activation
  completes.** Verify with `readlink -f /run/current-system` (should be
  the diff's store_path), the deployed `~/.config/oxwm/config.lua`
  symlink, and the helper in the profile bin — do not blindly re-switch.
- **Cursor theme/size**: `environment.sessionVariables.XCURSOR_THEME` /
  `XCURSOR_SIZE` in `desktop-envs/oxwm/host.nix` (renders to
  `/etc/pam/environment`, applied at next login). No `~/.Xresources`
  merge happens under greetd, so don't use `xresources` for this. Theme
  packages are dep-free (`simp1e-cursors`, `capitaine-cursors`);
  `kdePackages.breeze` drags Qt/Frameworks — avoid. Verify with
  `rg XCURSOR /etc/pam/environment` after a switch. Caveat: upstream
  oxwm hardcodes `XCreateFontCursor` for root/border cursors, so
  `XCURSOR_THEME` only reaches client windows unless patched. Patch:
  `desktop-envs/oxwm/patches/xcursor-theme.patch` (applied via
  `overrideAttrs` on the upstream package in `host.nix`,
  `XcursorLibraryLoadCursor` with font-cursor fallback; regenerated
  against the pinned v0.14.0 source — its `src/c/x11.h` + `translateC`
  layout differs from v0.13.0's direct `@cInclude`s). Bump: change
  the tag in `flake.nix`, `nix flake lock --update-input oxwm`,
  regenerate the patch.
- **Rule matching is substring, not equality**: `class` matches
  `res_class` (case-sensitive), `instance` matches `res_name`, `title`
  matches the window name — all via `indexOf` in `applyRules`
  (upstream `src/wm/core.zig`; semantics verified on v0.13.0 and
  v0.14.0). `tag` is 1-based, `monitor`
  is 0-based, both parsed; transient-for windows inherit their parent's
  monitor/tags and skip rules entirely. Unmatched windows fall back to
  the selected monitor + its current tagset ("whatever is focused").
  Verify live values with `xprop -root _NET_CLIENT_LIST`, then
  `xprop -id <win> WM_CLASS` (fresh `DISPLAY`/`XAUTHORITY` from
  `/proc/$(pgrep -x oxwm)/environ` — stale `/tmp/xauth_*` fails with
  "Authorization required"). Live: Steam `res_class=steam`,
  kdeconnect-sms `res_class=kdeconnect.sms`.
- **greetd/tuigreet needs `pkgs.xinit` + exported X config**: `services.xserver`
  alone does not install `startx`/`xinit` (SDDM launched X directly);
  tuigreet wraps X11 sessions in `startx /usr/bin/env`, so without
  `xinit` in `host.nix` `systemPackages` every login dies instantly
  with `exec startx not found` (session open/close churn in
  `journalctl -u greetd`). And `startx` runs X with no `-config`, so
  without `xserver.exportConfiguration = true` + an explicit
  `/etc/X11/xinit/xserverrc` (`-config /etc/X11/xorg.conf`), X never
  sees the ModulePaths and `(EE) Failed to load module "libinput"`
  leaves keyboard/mouse dead while the display works — check
  `~/.local/share/xorg/Xorg.0.log`. A display-manager switch does not
  kill the running DM process, so logout relaunches the old greeter —
  a reboot is required for the new DM to take over.
- **No `XDG_CURRENT_DESKTOP` in the greetd session** (only
  `DESKTOP_SESSION=oxwm`): apps that `.lower()` it unguarded crash at
  startup — persepolis 5.2.0 `useful_tools.py:89` (`NoneType` `.lower()`,
  exit 1; worked under Plasma where it was `KDE`). Declared
  `XDG_CURRENT_DESKTOP = "oxwm"` in `host.nix` `sessionVariables`
  (next-login only, like the cursor vars).
- **User timers fire logged-out** (`Linger=yes` keeps the user manager
  running with no session): `systemd.user.timers` fire then too, so
  dunst/PipeWire notifications are lost — gate session-dependent
  scripts on `systemctl --user is-active --quiet
  graphical-session.target` (see `helpers/nixpkgs-update-check.nix`).
- **Brightness is DDC/CI, not gamma**: the `brightness` helper uses
  `ddcutil` VCP 10 (hardware backlight, 0–100%, persists in the
  monitor, independent of the 2000K gamma ramp). Both Acer ED270R Ms
  answer on I2C; `ddcutil detect` / `getvcp 10 --display N` is the
  source of truth. Do NOT use `xrandr --brightness` or `gammastep -b`
  for this: they only dim via the gamma ramp and fight the
  temperature. (Fallback only: `gammastep -P -O 2000 -b LEVEL:LEVEL`.)
- **Click handlers**: `click = { command = ..., floating = true }`
  spawns the command; `terminal .. " -e btop"` is the bar's monitor
  pattern for ram/vram blocks.

## Verification

- `XDG_CONFIG_HOME=<dir with oxwm/config.lua> oxwm --validate` → `✓ config valid`.
- Helper prints expected values: `/etc/profiles/per-user/zachary/bin/vram-usage` → e.g. `26.5/31.9 GB`.
- After switch: `Super+Shift+R`, block appears in bar between its
  neighbours; click opens btop.