{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    # Nix specific tooling
    aws-lc
    nixfmt-rs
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
    any-nix-shell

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
    sqlite
    nettools
    bluetui

    # GUI Tools
    kdePackages.partitionmanager
    kdePackages.kjournald
    kdePackages.kclock
    kdePackages.kdialog
    kdePackages.kompare
    mission-center

    # Server tools
    nss_latest

    # Emulation
    wine64
    winetricks

    # Programming
    harper
    go
    gotools
    gopls
    python313Packages.python-lsp-server
    hx-lsp
    glib
  ];
}
