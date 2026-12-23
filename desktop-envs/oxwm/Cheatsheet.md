# oxwm Cheatsheet

Source of truth: `config.lua` in this directory (modkey = Super). oxwm does
not fall back to built-in default keybinds when a config file exists, so
this list is complete. In-session help: **Super+Shift+/** shows the
keybind overlay.

## Launch & session

| Keys | Action |
|---|---|
| Super+Return | Terminal (alacritty) |
| Super+D | App launcher (rofi, history-sorted) |
| Super+V | Notification history (rofi, newest first; pick re-displays) |
| Super+Shift+P | Print Settings (CUPS; queue is declarative in `hosts/king/printer`) |
| Super+Shift+X | Scanner (simple-scan, SANE/airscan) |
| Super+Q | Close focused window |
| Super+Shift+Q | Quit oxwm |
| Super+Shift+R | Restart oxwm (reloads config) |
| Super+Shift+L / lock key | Lock screen now (monitors off after 60s) |

## Focus & movement

| Keys | Action |
|---|---|
| Super+J / Super+K | Focus next / previous window |
| Super+Shift+J / Super+Shift+K | Swap focused window with next / previous |
| Super+Tab / Super+Shift+Tab | Next / previous non-empty tag |
| Super+Comma / Super+Period | Focus previous / next monitor |
| Super+Shift+Comma / Super+Shift+Period | Send focused window to previous / next monitor |

## Tags (workspaces)

| Keys | Action |
|---|---|
| Super+1–9 | View tag 1–9 |
| Super+Shift+1–9 | Move focused window to tag 1–9 |
| Super+Ctrl+1–9 | Toggle tag 1–9 into view (multi-tag view) |
| Super+Ctrl+Shift+1–9 | Toggle tag 1–9 on focused window |

Tags are per-monitor: tag 1 on the left monitor is independent of tag 1
on the right. Autostart placement (rules in `config.lua`):

- Monitor 0: tag 1 FireDragon, tag 2 Steam
- Monitor 1: tag 1 Vesktop, tag 2 Zed

## Layout

| Keys | Action |
|---|---|
| Super+N | Cycle layout |
| Super+C | Tiling layout |
| Super+M | Monocle layout (one window, full screen) |
| Super+G | Grid layout |
| Super+H / Super+L | Shrink / grow master window width |
| Super+I / Super+P | More / fewer master windows |
| Super+A | Toggle gaps on/off |
| Super+B | Toggle bar on/off |

Default layout is tiling; tags 2 and 9 use monocle.

## Window state

| Keys | Action |
|---|---|
| Super+Shift+F | Toggle fullscreen |
| Super+Shift+Space | Toggle floating |

## Media keys (no modifier)

| Keys | Action |
|---|---|
| Volume Up / Volume Down | ±3% with on-screen popup |
| Mute | Toggle mute with popup |
| Brightness Up / Down | ±5% both monitors (hardware DDC) with popup |

## Idle lock

`xautolock` (autostart) locks after 10 min idle, warning 30s ahead;
`lock-screen` then turns monitors off via DPMS after a further 60s
and restores DPMS off on unlock. While MPRIS media is Playing
(a video/tab), `maybe-lock` defers and the 10-min countdown
restarts — pausing the media lets the lock proceed. Needs a
re-login to start (Super+Shift+R does not re-run autostart).

## Notes

- Clicking a window focuses it; the RAM and VRAM blocks in the top bar open bottom (btm).
- `Super+Shift+R` reloads the config file but does **not** re-run
  autostart — new autostart entries need a re-login.