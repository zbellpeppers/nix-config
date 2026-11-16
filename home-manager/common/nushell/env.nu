# Nushell environment
# Ported from: xonsh rc.xsh ("Enviorment" section)
#
# Portable: no Nix-specific paths, so this file can be copied as-is to a
# non-Nix machine (e.g. Debian):
#   scp ~/.config/nushell/{config,env}.nu wifebox:~/.config/nushell/

# Editor (xonsh: $EDITOR / $VISUAL = "hx")
$env.EDITOR = "hx"
$env.VISUAL = "hx"

# Docker over the user socket
# (xonsh: $DOCKER_HOST = "unix://" + $XDG_RUNTIME_DIR + "/docker.sock")
if $env.XDG_RUNTIME_DIR? != null {
  $env.DOCKER_HOST = $"unix://($env.XDG_RUNTIME_DIR)/docker.sock"
}

# Extra PATH entries
# (xonsh: $PATH.append(...) for .local/bin, go/bin, .cargo/bin)
$env.PATH = ([
  $"($env.HOME)/.local/bin"
  $"($env.HOME)/go/bin"
  $"($env.HOME)/.cargo/bin"
] | append $env.PATH)

# Note: xonsh's $AUTO_CD is handled in config.nu via
#   $env.config.auto_cd_implicit = true
# (typing a bare directory name cds into it), plus zoxide's smarter `cd`.
