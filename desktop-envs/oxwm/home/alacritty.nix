{pkgs, ...}: {
  # Restored from home-manager/common/configs/alacritty/default.nix
  # (pruned in 82e6e897); scoped to oxwm — foot covers Wayland desktops.
  programs.alacritty = {
    enable = true;
    settings = {
      general = {
        live_config_reload = false;
      };
      window = {
        opacity = 0.9;
        blur = true;
        startup_mode = "Maximized";
      };
      scrolling = {
        history = 25000;
      };
      font = {
        normal = {
          family = "IosevkaTerm Nerd Font Mono";
          style = "Regular";
        };
        size = 12;
      };
      cursor = {
        style = {
          shape = "Beam";
          blinking = "Always";
        };
        thickness = 0.2;
      };
      terminal = {
        shell = "${pkgs.zellij}/bin/zellij";
      };
    };
  };
}
