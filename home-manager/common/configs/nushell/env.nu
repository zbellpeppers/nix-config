# nushell env — ported from xonsh rc.xsh (archived at archive/xonsh/hm-config/).
# HM session vars are sourced before this file (loadSessionVariables), so PATH
# already carries the system + HM entries.
$env.EDITOR = "hx"
$env.VISUAL = "zeditor"

# User bin dirs appended to PATH (kept for parity / future installs).
$env.PATH = ($env.PATH | append [
    $"($env.HOME)/.local/bin"
    $"($env.HOME)/go/bin"
    $"($env.HOME)/.cargo/bin"
])