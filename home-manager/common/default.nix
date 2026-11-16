{ pkgs, ... }:
{
  imports = [
    ./bash
    ./alacritty
    ./helix
    ./nushell
    ./starship
    ./tealdeer
    ./yazi
    ./zed-editor
    ./zellij
    ./xonsh
    ./zsh
  ];
  home.enableNixpkgsReleaseCheck = true;
  home.packages = with pkgs; [
    # Troubleshooting
    lazyjournal

    # Remote Access
    dbeaver-bin

    # Browser Related
    persepolis
    xclicker
    vivaldi
    vivaldi-ffmpeg-codecs
    brave-origin

    # Media
    vlc
    gimp

    # Communication
    goofcord
    protonmail-desktop

    # Office Apps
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
    trilium-desktop

    # Torrenting
    qbittorrent-enhanced
  ];
}
