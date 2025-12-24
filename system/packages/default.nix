{
  pkgs,
  inputs,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    # Shell
    nushell

    # Nix specific tooling
    nixfmt-rfc-style
    nixd
    inputs.ragenix.packages.x86_64-linux.default
    dconf2nix
    nix-prefetch-git
    nix-prefetch-github
    nix-doc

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

    # Language Servers
    rust-analyzer
    ruff
    nil
    lua-language-server
    jdt-language-server
    gopls
    ansible-lint

    # GUI Tools
    kdePackages.partitionmanager
    kdePackages.kjournald

    # Server tools
    nss_latest

    # Gaming related
    packwiz
  ];
}
