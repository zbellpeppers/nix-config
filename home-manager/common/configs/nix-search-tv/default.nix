{pkgs, ...}: {
  programs.nix-search-tv = {
    enable = true;
    # Upstream Linux defaults, made explicit (noogle left out: it indexes
    # noogle.dev code search, not needed for package/option lookup).
    # First run builds indexes under $XDG_CACHE_HOME/nix-search-tv
    # (refresh every 7d, upstream default); no config.json keys beyond this.
    settings.indexes = [
      "nixpkgs"
      "home-manager"
      "nur"
      "nixos"
    ];
    # Television integration stays off: programs.television is not enabled
    # on king (fzf is the finder). Flip enableTelevisionIntegration when
    # television lands.
  };

  # `ns`: upstream fzf wrapper (nixpkgs.sh from the pinned nixpkgs source
  # tree) — ctrl-n/h/a switch index, ctrl-s/o/w/i/p open source, homepage,
  # GitHub snippet search, nix-shell, full preview.
  home.packages = [
    (pkgs.writeShellApplication {
      name = "ns";
      runtimeInputs = with pkgs; [
        fzf
        nix-search-tv
      ];
      text = builtins.readFile "${pkgs.nix-search-tv.src}/nixpkgs.sh";
    })
  ];
}
