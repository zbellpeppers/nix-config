{pkgs, ...}: let
  bluetooth-autoconnect = pkgs.callPackage ../../modules/bluetooth-autoconnect/default.nix {};
in {
  environment.systemPackages = with pkgs; [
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

    # GUI Tools
    kdePackages.partitionmanager
    kdePackages.kjournald
    kdePackages.kclock
    kdePackages.kdialog
    kdePackages.kompare
    mission-center
    blueman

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

    # Media
    bluetooth-autoconnect
  ];
  systemd.services.bluetooth-autoconnect = {
    description = "Bluetooth autoconnect service";
    before = ["bluetooth.service"];
    wantedBy = ["bluetooth.service"];

    serviceConfig = {
      Type = "simple";
      ExecStart = "${bluetooth-autoconnect}/bin/bluetooth-autoconnect -d";
    };
  };
}
