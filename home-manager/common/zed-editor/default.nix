{ ... }: {
  programs.zed-editor = {
    enable = true;
    extensions = [
      "nix"
      "dockerfile"
      "material-icon-theme"
      "one-dark-pro"
      "docker-compose"
    ];
  };
}
