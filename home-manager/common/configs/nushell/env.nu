# Nushell environment
#
# Portable: no Nix-specific paths, so this file can be copied as-is to a
# non-Nix machine (e.g. Debian):
#   scp ~/.config/nushell/{config,env}.nu wifebox:~/.config/nushell/

# Editor (xonsh: $EDITOR / $VISUAL = "hx")
$env.EDITOR = "hx"
$env.VISUAL = "zeditor"

# # Utilize rootless docker
# $env.DOCKER_HOST = "unix:///run/user/1000/docker.sock"

# Extra PATH entries
# (xonsh: $PATH.append(...) for .local/bin, go/bin, .cargo/bin)
$env.PATH = ([
  $"($env.HOME)/.local/bin"
  $"($env.HOME)/go/bin"
  $"($env.HOME)/.cargo/bin"
] | append $env.PATH)
