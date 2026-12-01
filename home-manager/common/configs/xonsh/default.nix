{ pkgs, ... }: {
  xdg.configFile = {
    "xonsh/rc.xsh".text = builtins.readFile ./rc.xsh;
    "xonsh/aliases.xsh".text = builtins.readFile ./aliases.xsh;
  };
  home.packages = with pkgs; [
    xonsh
  ];
}
