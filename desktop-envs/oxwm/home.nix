{
  lib,
  pkgs,
  ...
}: let
  # Build-time validated: `oxwm --validate` fails the HM build on a Lua
  # error instead of leaving a broken session behind.
  validatedConfig =
    pkgs.runCommand "oxwm-config.lua" {
      nativeBuildInputs = [pkgs.oxwm];
      config = builtins.readFile ./config.lua;
      passAsFile = ["config"];
    } ''
      mkdir -p $TMPDIR/oxwm
      cp $configPath $TMPDIR/oxwm/config.lua
      XDG_CONFIG_HOME=$TMPDIR ${lib.getExe pkgs.oxwm} --validate
      cp $configPath $out
    '';
in {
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

  home.packages = with pkgs; [
    btop # bar RAM-block click target
    dmenu # Mod+D launcher
    picom # compositing (autostart)
    dunst # notifications (autostart)
    networkmanagerapplet # systray applet (autostart)
    redshift # constant 2000K via config.lua autostart
    pavucontrol # sink/source volume UI (dmenu)
    blueman # bluetooth manager + tray applet (autostart)
    xev # X11 keysym viewer (debug volume keys)
  ];

  # picom 13 exits immediately without an explicit backend
  # ("Backend not specified" FATAL in the session journal).
  xdg.configFile."picom/picom.conf".text = ''
    backend = "glx";
  '';

  xdg.configFile."oxwm/config.lua".source = validatedConfig;
}
