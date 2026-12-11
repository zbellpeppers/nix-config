# Single source of truth for xonsh's Python environment (xontribs + extra
# Python packages). Consumed by the interactive xonsh (`programs.xonsh` in
# hosts/king/programs/default.nix) — see skill `xonsh-xontribs`.
{ pkgs }:
ps: with pkgs; [
  xonsh.xontribs.xontrib-vox
  xonsh.xontribs.xontrib-jedi
  xonsh.xontribs.xonsh-direnv
  (callPackage ./xontrib-engine-autosuggest { })
]
