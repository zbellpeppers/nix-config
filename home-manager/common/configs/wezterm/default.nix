{ lib, pkgs, ... }: {
  programs.wezterm = {
    enable = true;
    settings = {
      color_scheme = "One Dark (Gogh)";      window_background_opacity = 0.9;
      scrollback_lines = 25000;
      font =
        lib.generators.mkLuaInline ''
          wezterm.font { family = "IosevkaTerm Nerd Font Mono", weight = "Regular" }
        '';
      font_size = 12;
      default_cursor_style = "BlinkingBar";
      cursor_thickness = "0.2cell";
      default_prog = [ "${pkgs.zellij}/bin/zellij" ];
      window_close_confirmation = "NeverPrompt";
    };
    extraConfig = ''
      wezterm.on('window-startup', function(window)
        window:maximize()
      end)
    '';
  };
}
