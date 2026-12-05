{
  pkgs,
  modules,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    # Helix keybinding trainer (self-maintained; not in nixpkgs)
    (pkgs.callPackage modules.helix-trainer { })
    # Nix specific tooling
    nixfmt-rs
    nixd
    nil
    nvd

    # CLI Tools
    wget
    pciutils
    p7zip
    unrar
    efibootmgr
    eza
    bat
    hwinfo
    grc
    age
    ethtool
    vulkan-tools
    exiftool
    imagemagick
    dig
    clinfo
    file
    helix
    ansible
    fzf
    zoxide
    wireguard-tools
    wl-clipboard-rs
    wl-clip-persist
    fd
    jq
    mdbook
    murex

    # Programming
    harper
    go
    gotools
    glib
    mojo-bin
    bash-language-server
    shellcheck
  ];
}
