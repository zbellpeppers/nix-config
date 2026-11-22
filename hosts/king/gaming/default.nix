{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    winetricks
    wine64
    scanmem # Game conqueror - cheat engine clone
    packwiz
    mrpack-install
    mangohud
    goverlay
    lutris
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
        proton-cachyos-bin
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
