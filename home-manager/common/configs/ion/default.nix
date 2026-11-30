{ ... }: {
  programs.starship.enableIonIntegration = true;
  home.shell.enableIonIntegration = true;
  programs.ion = {
    enable = true;
  };
}
