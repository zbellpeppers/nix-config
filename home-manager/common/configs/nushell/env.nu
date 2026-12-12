# nushell env — ported from the xonsh rc.xsh environment section.
# HM session vars are sourced before this file (loadSessionVariables), so PATH
# already carries the system + HM entries.
$env.EDITOR = "hx"
$env.VISUAL = "zeditor"

# User bin dirs appended to PATH (xonsh appended the same three; kept for
# parity / future installs).
$env.PATH = ($env.PATH | append [
    $"($env.HOME)/.local/bin"
    $"($env.HOME)/go/bin"
    $"($env.HOME)/.cargo/bin"
])