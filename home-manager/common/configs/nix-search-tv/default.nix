{
  config,
  lib,
  pkgs,
  ...
}: {
  programs.nix-search-tv = {
    enable = true;
    settings = {
      # Sources to be indexed
      indexes = [
        "nixpkgs"
        "home-manager"
        "nur"
        "nixos"
        "noogle"
      ];
      # How often the sources are fetched for updates
      update_interval = "48h";
    };
    # Television integration stays off unless television enabled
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
      "nix_search.py"
      "server.py"
      "index.html"
      "app.js"
      "preview.js"
      "style.css"
    ]);

  systemd = {
    user.enable = true;
    user.services = {
      nix-search-tv-web = {
        Install.WantedBy = ["default.target"];
        Service = {
          ExecStart = "${pkgs.python3}/bin/python3 ${config.xdg.configHome}/nix-search-tv-web/server.py --port 8506";
          Environment = ["PATH=${lib.makeBinPath [pkgs.nix-search-tv pkgs.coreutils]}"];
        };
      };
    };
  };
}
