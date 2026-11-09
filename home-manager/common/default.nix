{
  pkgs,
  inputs,
  ...
}:
# let
#   # appflowy = pkgs.callPackage ../../../../modules/appflowy {};
# in
{
  imports = [
    ./alacritty
    ./bash
    ./config
    ./helix
    ./starship
    ./tealdeer
    ./xonsh
    ./yazi
    ./zed-editor
    ./zellij
  ];

  home.enableNixpkgsReleaseCheck = true;
  home.packages = with pkgs; [
    # Remote Access
    dbeaver-bin

    # Browser Related
    persepolis
    xclicker
    vivaldi
    vivaldi-ffmpeg-codecs

    # Media
    vlc
    gimp

    # Communication
    goofcord
    protonmail-desktop

    # Office Apps
    kdePackages.skanpage
    proton-vpn
    onlyoffice-desktopeditors
    anki-bin # Broken as of 2026-08-03
    stirling-pdf # Broken 2026-08-28

    # Spell Checks and Dictionaries
    aspell
    aspellDicts.en

    # Programming
    gcc
    python313
    python313Packages.pip
    python313Packages.pynput
    lazydocker
    harper
    mojo-bin

    # General Apps
    speedcrunch
    fsearch
    via
    proton-authenticator
    copyq
    proton-pass
    kdePackages.yakuake
    trilium-desktop

    # Torrenting
    qbittorrent-enhanced
  ];
}
