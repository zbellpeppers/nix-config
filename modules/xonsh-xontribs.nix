# Single source of truth for what gets installed into xonsh's Python environment
# (xontribs + extra Python packages).
#
# Consumed in two places that must stay in lockstep:
#   - the NixOS `programs.xonsh` config (system/programs/default.nix) -> the shell
#     you launch interactively, and
#   - the prewarmed foot wrapper (home-manager/common/configs/foot/default.nix) ->
#     the millisecond prewarmed shell.
#
# The xonsh package's `extraPackages` is a function over the Python packages set
# (see nixpkgs pkgs/by-name/xo/xonsh/package.nix); a plain list is coerced to one,
# so returning a `ps: [...]` function satisfies both call sites directly.
{ pkgs }: ps: with pkgs; [
  xonsh.xontribs.xontrib-vox
  xonsh.xontribs.xontrib-jedi
  xonsh.xontribs.xonsh-direnv
]
