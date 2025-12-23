{ ... }:
{
  programs.zoxide = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.yazi = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.starship = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.lazygit = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.eza = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.carapace = {
    enableNushellIntegration = true;
    enable = true;

  };
  programs.nushell = {
    enable = true;
    configFile.source = "/home/zachary/nix-config/home-manager/common/nushell/config.nu";
  };
}
