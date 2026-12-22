# Sway Cheatsheet

Source of truth: `home/sway.nix` (modkey = Super). Workspaces are
global (no per-monitor tags): 1, 2 → DisplayPort-0; 3, 4, 5 →
DisplayPort-1. Autostart placement (for_window rules in `sway.nix`):

- Workspace 1: FireDragon · Workspace 2: Steam
- Workspace 3: Vesktop, KDE Connect SMS · Workspace 4: Zed
- Workspace 5: Proton Mail

## Launch & session

| Keys | Action |
|---|---|
| Super+Return | Terminal (foot) |
| Super+D | App launcher (rofi-wayland, history-sorted) |
| Super+V | Notification history (rofi, newest first; pick re-displays) |
| Super+Shift+P | Print Settings (CUPS; queue is declarative in `hosts/king/printer`) |
| Super+Shift+X | Scanner (simple-scan, SANE/airscan) |
| Super+Q | Close focused window |
| Super+Shift+Q | Quit Sway |
| Super+Shift+R | Reload Sway config |
| Super+Shift+L | Lock screen (swaylock) |

## Focus & movement

| Keys | Action |
|---|---|
| Super+J / Super+K | Focus next / previous window |
| Super+Shift+J / Super+Shift+K | Swap focused window with next / previous |
| Super+Tab | Back-and-forth between last two workspaces |
| Super+Comma / Super+Period | Focus previous / next monitor |
| Super+Shift+Comma / Super+Shift+Period | Send focused window to previous / next monitor |

## Workspaces

| Keys | Action |
|---|---|
| Super+1–9 | View workspace 1–9 |
| Super+Shift+1–9 | Move focused window to workspace 1–9 |

Multi-workspace view / multi-tag (oxwm Super+Ctrl+1–9) has no Sway
equivalent — dropped.

## Layout

| Keys | Action |
|---|---|
| Super+N | Cycle layout (splith → spliv → tabbed → stacking) |
| Super+C | Tiling (splith) |
| Super+M | Stacking (monocle approximation: one window + tab strip) |
| Super+G | Vertical split (grid approximation) |
| Super+H / Super+L | Shrink / grow master window width |
| Super+A | Toggle gaps on/off |
| Super+B | Toggle waybar on/off |

Num-master (oxwm Super+I/P) has no Sway equivalent — dropped.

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

`swayidle` (startup) locks after 10 min idle, monitors off 60s later;
locks before sleep.