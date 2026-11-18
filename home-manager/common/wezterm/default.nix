{ pkgs, lib, ... }: {
  programs.wezterm = {
    enable = true;
    settings = {
      color_scheme = "Catppuccin Mocha";
      font_size = 13;
      font = lib.generators.mkLuaInline ''wezterm.font("IosevkaTerm Nerd Font Mono")'';
      default_prog = [ "${pkgs.zellij}/bin/zellij" ];
      window_close_confirmation = "NeverPrompt";
    };
  };
}
