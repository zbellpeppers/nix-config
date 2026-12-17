{pkgs, ...}: {
  imports = [
    ./configs
    ./services
  ];
  home.enableNixpkgsReleaseCheck = true;
  home.packages = with pkgs; [
    lazyjournal
    dbeaver-bin
    persepolis
    xclicker
    vivaldi
    vivaldi-ffmpeg-codecs
    chromium # for college
    vesktop
    protonmail-desktop
    proton-vpn
    onlyoffice-desktopeditors
    anki-bin
    gcc
    python313
    python313Packages.pip
    python313Packages.pynput
    lazydocker
    speedcrunch
    fsearch
    via
    proton-authenticator
    copyq
    proton-pass
    trilium-desktop
    qbittorrent-enhanced
  ];
}
