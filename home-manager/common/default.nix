{pkgs, ...}: {
  imports = [
    ./configs
    ./services
  ];
  home.enableNixpkgsReleaseCheck = true;
  home.packages = with pkgs; [
    dbeaver-bin
    persepolis # for college
    vesktop
    protonmail-desktop
    proton-vpn
    proton-authenticator
    proton-pass
    onlyoffice-desktopeditors
    anki-bin
    lazydocker
    speedcrunch
    via
    trilium-desktop
    qbittorrent-enhanced
    stremio-linux-shell
    vlc
  ];
}
