{...}: {
  # picom 13 exits immediately without an explicit backend
  # ("Backend not specified" FATAL in the session journal).
  # vsync explicit: glx backend swaps on vblank (tearing fix).
  xdg.configFile."picom/picom.conf".source = ./configs/picom.conf;

  # bottom (btm): default layout minus the net widget — proc takes the
  # full bottom row instead of sharing it with net.
  xdg.configFile."bottom/bottom.toml".source = ./configs/bottom.toml;

  # Show notifications on the monitor with keyboard focus (default: primary
  # only, so popups were invisible when working on the second monitor).
  # Centered, oversized popups: origin/width/height are global-only in dunst
  # 1.13 (not rule-settable), so every notification gets the OSD treatment.
  # File MUST be named dunstrc — dunst 1.13 searches ~/.config/dunst/dunstrc
  # and silently falls back to defaults for dunst.conf (the bug that made
  # every earlier restart look unchanged).
  xdg.configFile."dunst/dunstrc".source = ./configs/dunstrc;
}
