{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    packwiz
    mrpack-install
    mangohud
    goverlay
    lutris
    rusty-path-of-building
    (callPackage ../../../modules/exiled-exchange/default.nix {})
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
      # Adds proton-ge-custom to steam compatability
      extraCompatPackages = [
        pkgs.proton-ge-bin
        pkgs.steamtinkerlaunch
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
