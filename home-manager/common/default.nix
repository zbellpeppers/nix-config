{ pkgs, ... }:
{
  imports = [
    ./configs
    ./services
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

    # Communication
    goofcord
    protonmail-desktop

    # Office Apps
    proton-vpn
    onlyoffice-desktopeditors
    anki-bin

    # Programming
    gcc
    python313
    python313Packages.pip
    python313Packages.pynput
    lazydocker
    # Required by the pi-rtk-optimizer pi extension (bash command rewriting)
    rtk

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
