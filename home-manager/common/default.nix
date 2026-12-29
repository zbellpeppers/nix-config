{pkgs, ...}: {
  imports = [
    ./configs
  ];
  home.enableNixpkgsReleaseCheck = true;
  home.packages = with pkgs; [
    dbeaver-bin
    persepolis # for college
    vesktop
    protonmail-desktop
    # nixpkgs pname "proton-vpn" fails the new pythonMetadataCheckPhase:
    # upstream setup.py declares name="proton-vpn-gtk-app", so no
    # dist-info matches the pname. Skip that check only.
    (proton-vpn.overrideAttrs (_: {dontCheckPythonMetadata = true;}))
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
