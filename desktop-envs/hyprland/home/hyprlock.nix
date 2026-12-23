{...}: {
  # Lock screen, Hyprland-native replacement for oxwm's i3lock
  # (black screen, password prompt). DPMS while locked is handled
  # by hypridle (660s listener), not by the locker itself.
  programs.hyprlock = {
    enable = true;
    settings = {
      general = {
        grace = 0;
      };
      background = {
        monitor = "";
        path = "";
        color = "rgba(0, 0, 0, 1)";
      };
      "input-field" = {
        monitor = "";
        size = "300, 50";
        position = "0, -80";
        halign = "center";
        valign = "center";
        font_family = "Iosevka Nerd Font";
        font_size = 16;
        color = "rgba(212, 212, 212, 1)";
        inner_color = "rgba(0, 0, 0, 0)";
        outer_color = "rgba(197, 134, 192, 1)"; # focused purple
        outline_thickness = 2;
        placeholder_text = "";
        hide_input = false;
      };
    };
  };
}
