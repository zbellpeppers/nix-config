{
  options,
  pkgs,
  lib,
  ...
}:
let
  rebuildExe = pkgs.writeShellScriptBin "oc-rebuild" ''
    exec ${pkgs.bash}/bin/bash /home/zachary/nix-config/rebuild.sh "$@"
  '';
in
{
  environment.systemPackages = [ rebuildExe ];

  security.sudo.extraRules = [
    {
      users = [ "zachary" ];
      commands = [
        {
          command = lib.getExe rebuildExe;
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];
  programs = {
    ydotool.enable = true;
    nix-ld = {
      enable = true;
      libraries =
        options.programs.nix-ld.libraries.default
        ++ (with pkgs; [
          glib # libglib-2.0.so.0, libgthread-2.0.so.0
          libGL # libGL.so.1
          mesa # additional GL libs
          python313Packages.numpy
        ]);
    };
  };
}
