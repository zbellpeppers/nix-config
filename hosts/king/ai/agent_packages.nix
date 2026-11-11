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
  ];
}
