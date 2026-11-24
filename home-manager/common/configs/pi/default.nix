{ ... }: {
  programs.pi-coding-agent = {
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
              id = "radiance";
              contextWindow = 196608;
            }
          ];
        };
      };
    };

    settings = {
      # Model and Thinking
      defaultProvider = "radiance";
      defaultModels = "radiance";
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
      ];
    };
  };
}
