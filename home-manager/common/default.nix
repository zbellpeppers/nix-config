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
    # In the user profile so home.activation scripts (which run with the
    # user-profile PATH, possibly against a stale system profile mid-switch)
    # can use it — see hermes/skills-wipe.xsh
    ripgrep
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
