{
  pkgs,
  ...
}:
let
  # appflowy = pkgs.callPackage ../../../../modules/appflowy {};
in
{
  imports = [
    ./bash
    ./config
    ./fish
    ./micro
    ./tealdeer
    ./vscode
    ./zsh
  ];
  home.enableNixpkgsReleaseCheck = true;
  home.packages = with pkgs; [
    # Entertainment
    stremio
    
    # Remote Access
    rustdesk-flutter

    # Gaming
    prismlauncher
    ferium
    mangohud
    wineWowPackages.waylandFull
    winetricks
    protontricks
    mono
    lutris

    # Browser Related
    persepolis
    xclicker
    vivaldi
    vivaldi-ffmpeg-codecs

    # Entertainment
    vlc

    #Communication
    vesktop

    # Office Apps
    kdePackages.skanpage
    protonmail-desktop
    protonvpn-gui
    onlyoffice-desktopeditors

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

    # Torrenting
    calibre
    qbittorrent-enhanced
  ];
}
