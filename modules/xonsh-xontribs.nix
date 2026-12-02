# Single source of truth for xonsh's Python environment (xontribs + extra
# Python packages). Consumed by both the interactive shell and the prewarmed
# foot wrapper — see skill `xonsh-xontribs`.
{ pkgs }: ps: with pkgs; [
  xonsh.xontribs.xontrib-vox
  xonsh.xontribs.xontrib-jedi
  xonsh.xontribs.xonsh-direnv
]
