{
  pkgs,
  modules,
  inputs,
  ...
}: {
  environment.systemPackages = with pkgs; [
    # Helix keybinding trainer (self-maintained; not in nixpkgs)
    (pkgs.callPackage modules.helix-trainer {})

    # Best web browser
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Privacy focused browser
    firedragon-bin

    # Nix specific tooling
    alejandra
    nixd
    nvd
    nushell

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
    atuin
    wireguard-tools
    wl-clipboard-rs
    wl-clip-persist
    fd
    jq
    mdbook
    restic

    # Programming
    harper
    go
    gotools
    glib
    bash-language-server
    shellcheck
    python3
    nu-lint
    nufmt
    ruff
    ty
  ];
}
