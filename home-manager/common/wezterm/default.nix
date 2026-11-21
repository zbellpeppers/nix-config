{ pkgs, lib, ... }: {
  programs.wezterm = {
    enable = true;
    settings = {
      color_scheme = "Catppuccin Mocha";
      font_size = 13;
      pane_startup_directory = "~/nix-config";
      font = lib.generators.mkLuaInline ''wezterm.font("IosevkaTerm Nerd Font Mono")'';
      default_prog = [ "${pkgs.zellij}/bin/zellij" ];
      window_close_confirmation = "NeverPrompt";
    };
    extraConfig = ''
      local maximized = {}
      wezterm.on('window-focus-changed', function(window, pane)
        local id = window:window_id()
        if not maximized[id] then
          maximized[id] = true
          window:maximize()
        end
      end)
    '';
  };
}
