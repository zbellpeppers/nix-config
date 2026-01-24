{pkgs, ...}:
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
    # rustdesk-flutter
    dbeaver-bin

    # Gaming
    prismlauncher
    mangohud
    winetricks
    wineWowPackages.waylandFull
    mono
    lutris

    # Browser Related
    persepolis
    xclicker
    vivaldi
    vivaldi-ffmpeg-codecs

    # Media
    vlc

    # Communication
    vesktop

    # Office Apps
    kdePackages.skanpage
    # protonmail-desktop
    protonvpn-gui
    onlyoffice-desktopeditors
    trilium-desktop
    anki
    stirling-pdf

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
