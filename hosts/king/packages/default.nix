{
  pkgs,
  modules,
  ...
}:
let
  # Prewarmed wrappers must pin the same xonsh `programs.xonsh` installs
  # (WITH the xontribs), not a bare pkgs.xonsh off PATH.
  xonshWithXontribs = pkgs.xonsh.override {
    extraPackages = import ../../../modules/xonsh/xontribs.nix { inherit pkgs; };
  };
in
{
  environment.systemPackages = with pkgs; [
    # Helix keybinding trainer (self-maintained; not in nixpkgs)
    (pkgs.callPackage modules.helix-trainer { })
    # Nix specific tooling
    nixfmt-rs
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
    wireguard-tools
    wl-clipboard-rs
    wl-clip-persist
    fd
    jq
    mdbook
    restic
    # Reserved-session xonsh launchers (screen/tmux/zellij wrappers)
    (pkgs.callPackage modules.xonsh-prewarmed { xonsh = xonshWithXontribs; })

    # Programming
    harper
    go
    gotools
    glib
    bash-language-server
    shellcheck
    python3
    nu-lint
  ];
}
