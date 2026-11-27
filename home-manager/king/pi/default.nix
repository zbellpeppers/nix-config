{ pkgs, ... }: {
  home.packages = with pkgs; [
    nur.repos.mattrobenolt.qmd
  ];
  programs.pi-coding-agent = {
    enable = true;
    context = ./context.md;

    models = {
      providers = {
        radiance = {
          api = "openai-completions";
          # pi resolves apiKey values starting with "!" by running the rest as a
          # shell command and using stdout as the key (models.json feature).
          apiKey = "!cat /run/agenix/radiance_api_key";
          baseUrl = "http://127.0.0.1:8000/v1";
          models = [
            {
              id = "qwen";
              contextWindow = 200000;
            }
            {
              id = "inkling";
              contextWindow = 262144;
            }
          ];
        };
      };
    };

    settings = {
      # Model and Thinking
      defaultProvider = "radiance";
      defaultModel = "radiance";
      defaultThinkingLevel = "xhigh";

      # Tools
      defaultTools = [
        "read"
        "bash"
        "edit"
        "write"
        "grep"
        "find"
        "ls"
      ];

      # Resources
      packages = [
        "npm:pi-open-tui"
        "npm:billion-context"
        "npm:pi-subagents"
        "npm:pi-memory"
        "npm:@heyhuynhgiabuu/pi-pretty"
        "npm:@juicesharp/rpiv-ask-user-question"
        "npm:@juicesharp/rpiv-todo"
        "npm:context-mode"
      ];
      extensions = [
        "pi-open-tui"
        "billion-context"
        "pi-subagents"
        "pi-memory"
        "pi-pretty"
        "rpiv-ask-user-question"
        "rpiv-todo"
        "context-mode"
      ];
    };
  };
}
