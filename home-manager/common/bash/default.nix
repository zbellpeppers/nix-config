{ ... }: {
  # Login shell is bash; interactive shells immediately exec into zellij,
  # whose panes run xonsh (zellij `default_shell`). The generated
  # ~/.bashrc (programs.bash, written by home-manager) is sourced first so
  # zellij inherits the user environment; it is NOT re-sourced in the
  # xonsh panes, avoiding a recursion loop.
  #
  # Skipped for:
  #   - non-interactive shells (scripts, `bash -c`, nixos-rebuild hooks)
  #   - ssh sessions (no tty to run a full-screen TUI in)
  #   - when zellij is not on PATH
  # Escape hatch inside a session: `exit` zellij, or start bash with
  # `bash --noprofile` if you really need bare bash.
  programs.bash = {
    enable = true;
    bashrcExtra = ''
      if [[ $- == *i* && -z "$SSH_CLIENT" ]]; then
        if command -v zellij >/dev/null 2>&1; then
          exec zellij
        fi
      fi
    '';
  };
}
