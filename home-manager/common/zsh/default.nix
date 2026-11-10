{ ... }: {
  programs.zsh = {
    enable = true;

    autosuggestion = {
      enable = true;
      strategy = [ "completion" ];
    };

    history = {
      append = true;
      expireDuplicatesFirst = true;
      ignoreAllDups = true;
      ignoreSpace = true;
      save = 25000;
      size = 25000;
    };

    historySubstringSearch = {
      enable = true;
    };

    fastSyntaxHighlighting = {
      enable = true;
    };

    antidote = {
      enable = true;
      plugins = [
        "none9632/zsh-sudo"
        "MichaelAquilina/zsh-you-should-use"
        "ajeetdsouza/zoxide"
      ];
    };
  };
}
