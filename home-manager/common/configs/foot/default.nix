{ pkgs, ... }: {
  programs.foot = {
    enable = true;
    settings = {
      main = {
        shell = "${pkgs.zellij}/bin/zellij";
        initial-window-mode = "maximized";
        # fontconfig format: family + attributes
        font = "IosevkaTerm Nerd Font Mono:size=12";
      };
      scrollback = {
        lines = "25000";
      };
      # Monokai Pro (foot's bundled theme: codeberg.org/dnkl/foot themes/)
      colors-dark = {
        background = "2D2A2E";
        foreground = "FCFCFA";
        regular0 = "403E41";
        regular1 = "FF6188";
        regular2 = "A9DC76";
        regular3 = "FFD866";
        regular4 = "FC9867";
        regular5 = "AB9DF2";
        regular6 = "78DCE8";
        regular7 = "FCFCFA";
        bright0 = "727072";
        bright1 = "FF6188";
        bright2 = "A9DC76";
        bright3 = "FFD866";
        bright4 = "FC9867";
        bright5 = "AB9DF2";
        bright6 = "78DCE8";
        bright7 = "FCFCFA";
      };
    };
  };
}
