{ pkgs, modules, ... }: let
  # Same xonsh `programs.xonsh` installs (WITH xontribs), pinned into the
  # prewarmed wrapper so foot lands in a reserved xonsh session instantly.
  # Identical callPackage args as hosts/king/packages → same store path.
  xonshWithXontribs =
    pkgs.xonsh.override
    { extraPackages = import ../../../../modules/xonsh/xontribs.nix { inherit pkgs; }; };
  xonshPrewarmed = pkgs.callPackage modules.xonsh-prewarmed { xonsh = xonshWithXontribs; };
in {
  programs.foot = {
    enable = true;
    settings = {
      main = {
        shell = "${xonshPrewarmed}/bin/xonsh-prewarmed-zellij";
        initial-window-mode = "maximized";
        # fontconfig format: family + attributes
        font = "IosevkaTerm Nerd Font Mono:size=12";
        # copy-on-highlight: default "primary" only feeds middle-click;
        # "both" also puts the selection on the regular clipboard (Ctrl+V)
        selection-target = "both";
      };
      scrollback = {
        lines = "20000";
      };
      # Gruvbox (foot's bundled theme: codeberg.org/dnkl/foot themes/)
      colors-dark = {
        background = "282828";
        foreground = "ebdbb2";
        regular0 = "282828";
        regular1 = "cc241d";
        regular2 = "98971a";
        regular3 = "d79921";
        regular4 = "458588";
        regular5 = "b16286";
        regular6 = "689d6a";
        regular7 = "a89984";
        bright0 = "928374";
        bright1 = "fb4934";
        bright2 = "b8bb26";
        bright3 = "fabd2f";
        bright4 = "83a598";
        bright5 = "d3869b";
        bright6 = "8ec07c";
        bright7 = "ebdbb2";
      };
    };
  };
}
