{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    # Shell
    nushell

    # Nix specific tooling
    nixfmt
    nixd
    dconf2nix
    nix-prefetch
    nix-prefetch-git
    nix-prefetch-github
    nix-doc
    alejandra
    # any-nix-shell
    nvd
    manix
    nix-init

    # CLI Tools
    wget
    pciutils
    p7zip
    fastfetch
    ddcutil
    unrar
    appimage-run
    efibootmgr
    eza
    bat
    hwinfo
    tealdeer
    grc
    wl-clipboard-rs
    age
    sops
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
    sqlite
    nettools

    # GUI Tools
    kdePackages.partitionmanager
    kdePackages.kjournald
    kdePackages.kclock
    kdePackages.kdialog
    kdePackages.kompare

    # Server tools
    nss_latest

    # Emulation
    wine64Packages.unstableFull
    winetricks

    # Programming
    harper
    go
    gotools
    python313Packages.python-lsp-server
    hx-lsp
    glib
    grim
  ];
}
