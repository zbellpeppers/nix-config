{ pkgs, ... }: {
  # # FOR DWARF-THERAPIST ONLY
  # boot.kernel.sysctl."kernel.yama.ptrace_scope" = 0;

  environment.systemPackages = with pkgs; [
    scanmem # Game conqueror - cheat engine clone
    packwiz
    mrpack-install
    mangohud
    # goverlay #! Broken on 2026-10-03
    # lutris
    (pkgs.lutris.override {
      # Intercept buildFHSEnv to modify target packages
      buildFHSEnv =
        args:
        pkgs.buildFHSEnv (
          args
          // {
            multiPkgs =
              envPkgs:
              let
                # Fetch original package list
                originalPkgs = args.multiPkgs envPkgs;

                # Disable tests for openldap
                customLdap = envPkgs.openldap.overrideAttrs (_: {
                  doCheck = false;
                });
              in
              # Replace broken openldap with the custom one
              builtins.filter (p: (p.pname or "") != "openldap") originalPkgs ++ [ customLdap ];
          }
        );
    })
    rusty-path-of-building
    (callPackage ../../../modules/exiled-exchange/default.nix { })
    (callPackage ../../../modules/scalpel/default.nix { })
    # (callPackage ../../../modules/dwarftherapist/default.nix {}) # Remove boot setting when removing this
  ];

  programs = {
    gamemode.enable = true;

    java = {
      enable = true;
      package = pkgs.zulu;
    };

    steam = {
      enable = true;
      remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
      dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
      localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
      extraCompatPackages = with pkgs; [
        proton-ge-bin
      ];
      gamescopeSession = {
        enable = true;
      };
      protontricks.enable = true;
    };

    gamescope = {
      enable = true;
      capSysNice = true;
    };
  };
}
