{...}: {
  # bottom (btm): default layout minus the net widget — proc takes the
  # full bottom row instead of sharing it with net. Copied from oxwm.
  xdg.configFile."bottom/bottom.toml".source = ./configs/bottom.toml;

  # Show notifications on the monitor with keyboard focus, centered
  # oversized popups. Copied from oxwm. File MUST be named dunstrc —
  # dunst 1.13 searches ~/.config/dunst/dunstrc.
  xdg.configFile."dunst/dunstrc".source = ./configs/dunstrc;
}
