{
  inputs,
  lib,
  pkgs,
  ...
}: let
  # Build-time validated with the same upstream package the session
  # runs (tag-pinned in flake.nix): `oxwm --validate` fails the HM
  # build on a Lua error instead of leaving a broken session behind.
  validatedConfig =
    pkgs.runCommand "oxwm-config.lua" {
      nativeBuildInputs = [inputs.oxwm.packages.${pkgs.stdenv.hostPlatform.system}.oxwm];
      config = builtins.readFile ../config.lua;
      autostart = builtins.readFile ../autostart.lua;
      passAsFile = ["config" "autostart"];
    } ''
      mkdir -p $TMPDIR/oxwm
      cp $configPath $TMPDIR/oxwm/config.lua
      cp $autostartPath $TMPDIR/oxwm/autostart.lua
      XDG_CONFIG_HOME=$TMPDIR ${lib.getExe pkgs.oxwm} --validate
      cp $configPath $out
    '';
in {
  xdg.configFile."oxwm/config.lua".source = validatedConfig;
  xdg.configFile."oxwm/autostart.lua".source = ../autostart.lua;
}
