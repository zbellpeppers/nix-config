{ pkgs, ... }:
# let
#   # appflowy = pkgs.callPackage ../../../../modules/appflowy {};
# in
{
  imports = [
    ./alacritty
    ./bash
    ./config
    ./helix
    ./nushell
    ./tealdeer
    ./vscode
    ./yazi
    ./zellij
  ];

  home.enableNixpkgsReleaseCheck = true;
  home.packages = with pkgs; [
    # Remote Access
    rustdesk-flutter

    # Gaming
    prismlauncher
    mangohud
    winetricks
    wineWowPackages.waylandFull
    protontricks
    mono
    lutris

    # Browser Related
    ladybird
    persepolis
    xclicker
    vivaldi
    vivaldi-ffmpeg-codecs

    # Media
    vlc
    stremio

    # Communication
    vesktop

    # Office Apps
    kdePackages.skanpage
    protonmail-desktop
    protonvpn-gui
    onlyoffice-desktopeditors
    trilium-desktop

    # Spell Checks and Dictionaries
    aspell
    aspellDicts.en

    # Programming
    gcc
    kdePackages.kate
    python313
    python313Packages.pip
    pipx

    # General Apps
    speedcrunch
    fsearch
    via
    proton-authenticator
    copyq
    proton-pass

    # Torrenting
    calibre
    qbittorrent-enhanced
  ];
}
