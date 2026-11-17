{ pkgs, ... }: {
  programs.zed-editor = {
    defaultEditor = true;
    enable = true;
    extensions = [
      "nix"
      "dockerfile"
      "material-icon-theme"
      "one-dark-pro"
      "harper"
      "colored-zed-icons-theme"
      "rainbow-csv"
      "golangci-lint"
      "ansible"
      "r"
      "git-firefly"
      "nu"
    ];
    mutableUserSettings = true;
    enableMcpIntegration = true;
    extraPackages =  with pkgs; [
      nixd
      nil
      nushell
      nu-lint
    ];
  };
}
