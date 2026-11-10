{ pkgs, ... }: {
  programs.zed-editor = {
    defaultEditor = true;
    enable = true;
    extensions = [
      "nix"
      "dockerfile"
      "material-icon-theme"
      "one-dark-pro"
      "docker-compose"
      "harper"
      "colored-zed-icons-theme"
      "rainbow-csv"
      "colorizer"
      "golangci-lint"
      "ansible"
      "r"
      "mcp-server-github"
    ];
    extraPackages = with pkgs; [
      nixd
    ];
  };
}
