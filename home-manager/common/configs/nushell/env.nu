# nushell env — environment setup for king's interactive shell.
# HM session vars are sourced before this file (loadSessionVariables), so PATH
# already carries the system + HM entries.
$env.EDITOR = "hx"
$env.VISUAL = "zeditor"

# pi-background-tasks feature lanes: process-only, matching the pi-web unit
# env (home-manager/king/pi-web/default.nix). Terminal pi has no unit env, so
# it defaults to every lane on; this trims the never-used delegate/fusion
# lanes + derived bg_result and keeps bg_run/bg_logs/bg_status/bg_kill.
# 2026-12-12.
$env.PI_BG_FEATURES = "process"

# User bin dirs appended to PATH (kept for parity / future installs).
$env.PATH = ($env.PATH | append [
    $"($env.HOME)/.local/bin"
    $"($env.HOME)/go/bin"
    $"($env.HOME)/.cargo/bin"
])