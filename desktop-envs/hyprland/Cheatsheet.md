# Hyprland Cheatsheet (draft — not the live desktop)

Source of truth: `home/hyprland.nix` (modkey = Super). This is a
draft replication of `desktop-envs/oxwm/` for comparison; the live
desktop stays `desktop = "oxwm"` until someone flips
`hosts/default.nix`. Hyprlang is deprecated since 0.55 in favour of
Lua but still supported through 0.57 — migrate to
`configType = "lua"` before it is removed.

**First-login verification (unverified in this draft):**
`hyprctl monitors` (monitor names assumed `DP-1`/`DP-2`; oxwm used
xrandr's `DisplayPort-0/1`) and `hyprctl clients` (window classes
carried over from oxwm's verified `res_class` values; Wayland apps
report their app_id instead).

## Launch & session

| Keys | Action |
|---|---|
| Super+Return | Terminal (foot, zellij shell) |
| Super+D | App launcher (rofi, history-sorted) |
| Super+V | Notification history (rofi, newest first; pick re-displays) |
| Super+Shift+P | Print Settings (CUPS) |
| Super+Shift+X | Scanner (simple-scan) |
| Super+Shift+S | Screenshot (grim + slurp: save + clipboard) |
| Super+Q | Close focused window |
| Super+Shift+Q | Quit Hyprland |
| Super+Shift+R | Reload config (`hyprctl reload`; does not re-run exec-once) |
| Super+Shift+L / lock key | Lock screen (hyprlock) |

## Focus & movement

| Keys | Action |
|---|---|
| Super+J / Super+K | Focus next / previous window (master `cyclenext`/`cycleprev`) |
| Super+Shift+J / Super+Shift+K | Swap focused window with next / previous |
| Super+Tab / Super+Shift+Tab | Back-and-forth between last two workspaces |
| Super+Comma / Super+Period | Focus previous / next monitor |
| Super+Shift+Comma / Super+Shift+Period | Move focused window to previous / next workspace |

## Workspaces

| Keys | Action |
|---|---|
| Super+1–9 | View workspace 1–9 |
| Super+Shift+1–9 | Move focused window to workspace 1–9 (view stays put) |

Workspaces are **global** — oxwm's per-monitor tags don't exist
here. Autostart placement (window rules in `hyprland.nix`):

- Workspace 1 (DP-1): FireDragon · Workspace 2 (DP-1): Steam
- Workspace 3 (DP-2): Vesktop, KDE Connect SMS · Workspace 4 (DP-2): Zed
- Workspace 5 (DP-2): Proton Mail

Super+Ctrl+1–9 (multi-tag view / toggle tag on window) has no
Hyprland equivalent — dropped.

## Layout

| Keys | Action |
|---|---|
| Super+N | Cycle layout (master ↔ dwindle) |
| Super+C | Master layout |
| Super+M | Maximize (monocle approximation: one window, keeps gaps) |
| Super+G | Dwindle layout (grid approximation) |
| Super+H / Super+L | Shrink / grow master window width (master only) |
| Super+I / Super+P | More / fewer master windows (master only) |
| Super+A | Toggle gaps on/off |
| Super+B | Toggle waybar on/off |

Default layout is master; oxwm's per-tag monocle (tags 2 and 9)
has no equivalent — dropped.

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

`hypridle` (home/hypridle.nix): locks at 10 min idle, turns
monitors off 60s into the lock, restores DPMS on resume. No
pre-lock warning notification (xautolock's `-notify 30` has no
hypridle equivalent in this draft).

## Dropped from oxwm

- Super+Shift+Slash keybind overlay (no equivalent)
- Per-monitor tags, multi-tag view, per-tag layouts
- Bar click-to-open `btm` is preserved via waybar `on-click`

## Notes

- Clicking a window focuses it; the RAM and VRAM blocks in the top
  bar open bottom (btm) via `foot -e btm`.
- `Super+Shift+R` reloads the config but does **not** re-run
  exec-once — new autostart entries need a re-login.
- Color temperature: `gammastep -O 2000` (constant 2000K), the
  Wayland fork of redshift.