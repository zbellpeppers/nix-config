{ pkgs, ... }:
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
    ./zsh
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
    anki-bin
    stirling-pdf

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
