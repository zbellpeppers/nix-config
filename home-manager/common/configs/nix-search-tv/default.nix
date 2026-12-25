{
  config,
  lib,
  pkgs,
  ...
}: {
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

  # Web frontend over the same local index (no rate limits, unlike
  # searchix): static per-index JSON served on :8506, filtering in the
  # browser. Stdlib-Python, 127.0.0.1 only. (The server-side variant
  # on :8505 was tried and dropped — B had no search lag.)
  xdg.configFile = lib.listToAttrs (map (name: {
      name = "nix-search-tv-web/${name}";
      value.source = ./web/${name};
    }) [
      "common.py"
      "server_b.py"
      "b.html"
      "b.js"
      "preview.js"
      "style.css"
    ]);

  systemd = {
    user.enable = true;
    user.services = {
      nix-search-tv-web-b = {
        Install.WantedBy = ["default.target"];
        Service = {
          ExecStart = "${pkgs.python3}/bin/python3 ${config.xdg.configHome}/nix-search-tv-web/server_b.py --port 8506";
          Environment = ["PATH=${lib.makeBinPath [pkgs.nix-search-tv pkgs.coreutils]}"];
        };
      };
    };
  };
}
