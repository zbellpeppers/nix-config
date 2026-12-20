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
  home.packages = with pkgs; [
    alacritty # X11 terminal (foot is Wayland-only)
    dmenu # Mod+D launcher
    picom # compositing (autostart)
    dunst # notifications (autostart)
    networkmanagerapplet # systray applet (autostart)
  ];

  xdg.configFile."oxwm/config.lua".source = validatedConfig;
}
