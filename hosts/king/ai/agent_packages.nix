# Requested / missing Agent packages
# Packages the agent needed but that were missing from the system.
# Add here after confirming availability via mcp-nixos.
# Keep this list tidy — it grows over time.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    python3Packages.pyyaml
    yq # YAML/XML/TOML processing (jq-style)
    ripgrep # fast code/text search
    tree # directory listings
    zip
    unzip
    pandoc # document conversion (md, docx, pdf, ...)
    ffmpeg # audio/video processing
    imagemagick # image processing
    yt-dlp # media/web downloads
    delta # syntax-highlighted git pager
    tesseract # OCR
    tmux # terminal multiplexing / persistent sessions
    httpie # human-friendly HTTP client
    htop # process viewer
    ncdu # disk usage analysis
    entr # re-run commands on file change
    gdb # diagnostic tool
    gh
    openssl
    btop-rocm
    gnumake

    # Less common but useful agent tools (verified in nixpkgs 2026-11-11)
    duckdb # in-process SQL over CSV/JSON/Parquet files
    poppler-utils # pdftotext, pdfinfo — PDF text extraction
    unar # universal archive extraction (rar, 7z, iso, cab, ...)
    moreutils # sponge, slurp, peek, and other small utilities
    xmlstarlet # XML querying and manipulation
    csvkit # CSV inspection/conversion (csvlook, csvsql, ...)
    sox # audio processing CLI
    parallel # GNU parallel — run commands across datasets/CPU
    dos2unix # line-ending conversion
    ast-grep # structural code search/rewrite
    glow # terminal markdown/man rendering
    socat # Swiss-army socket/network utility
    expect # automate interactive prompts
    asciinema # terminal session recording
    rclone # cloud storage sync
    dust # disk usage summary (modern ncdu-style)
    vips # fast image processing for large images
    xxd
  ];
}
