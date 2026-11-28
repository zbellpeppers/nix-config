{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    # Nix specific tooling
    nixfmt-rs
    nixd
    nil
    nix-prefetch
    nix-prefetch-git
    nix-prefetch-github
    nvd
    any-nix-shell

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
    nettools
    jq
    dep-tree

    # GUI Tools
    mission-center

    # Programming
    harper
    go
    gotools
    hx-lsp
    glib
    nushell
  ];
}
