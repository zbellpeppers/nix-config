{ pkgs, modules, ... }:
{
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
    # FireDragon — Garuda's privacy-hardened Firefox (self-maintained; see
    # modules/firedragon). Bundles uBlock Origin + LibreWolf-derived policies.
    (pkgs.callPackage modules.firedragon { })
    goofcord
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
