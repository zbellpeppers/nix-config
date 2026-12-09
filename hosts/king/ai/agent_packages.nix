# Agent-requested packages; add after confirming availability via mcp-nixos.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    git # also in ~/.profile via home-manager programs.git; system copy gives
        # /run/current-system/sw/bin/git for root-context tools (nix-agent's
        # sudo'd nixos-rebuild evaluates the flake as root and needs git)
    yq # YAML/XML/TOML processing (jq-style)
    ripgrep
    zip
    unzip
    pandoc
    ffmpeg
    yt-dlp
    delta # syntax-highlighted git pager
    tesseract # OCR
    gh
    openssl
    gnumake

    # Less common but useful agent tools (verified in nixpkgs 2026-11-11)
    duckdb # in-process SQL over CSV/JSON/Parquet
    poppler-utils # pdftotext, pdfinfo
    unar # universal archive extraction (rar, 7z, iso, cab, ...)
    moreutils # sponge, slurp, peek, ...
    ast-grep # structural code search/rewrite
    rclone
    dust
    vips # fast image processing
    xxd
  ];
}
