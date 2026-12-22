{...}: {
  # bottom (btm): default layout minus the net widget — proc takes the
  # full bottom row instead of sharing it with net.
  xdg.configFile."bottom/bottom.toml".source = ./configs/bottom.toml;

  # Show notifications on the monitor with keyboard focus (default:
  # primary only, so popups were invisible when working on the second
  # monitor). Centered, oversized popups. File MUST be named dunstrc —
  # dunst searches ~/.config/dunst/dunstrc.
  xdg.configFile."dunst/dunstrc".source = ./configs/dunstrc;
}
