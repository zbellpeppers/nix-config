{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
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
    nushell
    nu-lint
    mdbook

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
