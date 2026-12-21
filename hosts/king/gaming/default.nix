{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    winetricks
    wine64
    scanmem # Game conqueror - cheat engine clone
    packwiz
    mrpack-install
    mangohud
    goverlay
    gamescope # nested compositor for Steam launch options (pointer lock under oxwm)
    lutris
    rusty-path-of-building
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
      protontricks.enable = true;
    };

    # capSysNice must stay off: its setuid wrapper in /run/wrappers/bin
    # fails to inherit capabilities inside Steam's bwrap, breaking
    # gamescope launch options ("failed to inherit capabilities").
    gamescope.enable = true;
  };
}
