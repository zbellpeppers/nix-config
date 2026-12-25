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

  # Web frontends over the same local index (no rate limits, unlike
  # searchix). A (:8505) filters server-side; B (:8506) serves static
  # per-index JSON and filters in the browser. Both stdlib-Python,
  # 127.0.0.1 only. Compare the two, then drop the loser.
  xdg.configFile = lib.listToAttrs (map (name: {
      name = "nix-search-tv-web/${name}";
      value.source = ./web/${name};
    }) [
      "common.py"
      "server_a.py"
      "server_b.py"
      "a.html"
      "a.js"
      "b.html"
      "b.js"
      "preview.js"
      "style.css"
    ]);

  systemd = {
    user.enable = true;
    user.services = {
      nix-search-tv-web-a = {
        Install.WantedBy = ["default.target"];
        Service = {
          ExecStart = "${pkgs.python3}/bin/python3 ${config.xdg.configHome}/nix-search-tv-web/server_a.py --port 8505";
          Environment = ["PATH=${lib.makeBinPath [pkgs.nix-search-tv pkgs.coreutils]}"];
        };
      };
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
