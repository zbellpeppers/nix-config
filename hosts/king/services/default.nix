{
  config,
  lib,
  pkgs,
  ...
}: {
  services = {
    syncthing = {
      enable = true;
      openDefaultPorts = true;
      settings = {
        user = "zachary";
      };
      guiPasswordFile = config.age.secrets.syncthing_pass.path;
      relay.enable = true;
    };

    keyd = {
      enable = true;
      keyboards = {
        default = {
          ids = ["*"];
          settings = {
            main = {
              space = "macro2(0, 0, space)";
            };
          };
        };
      };
    };

    open-webui = {
      enable = true;
      host = "0.0.0.0";
      openFirewall = true;
      environment = {
        ANONYMIZED_TELEMETRY = "False";
        DO_NOT_TRACK = "True";
        SCARF_NO_ANALYTICS = "True";
        OLLAMA_BASE_URL = "http://192.168.5.30";
        ENABLE_AUTOCOMPLETE_GENERATION = "False";
        ENABLE_WEB_SEARCH = "True";
        WEB_SEARCH_RESULT_COUNT = "5";
        WEB_SEARCH_ENGINE = "searxng";
        SEARXNG_QUERY_URL = "https://searxng.bpf.onl/search?q=<query>";
      };
    };

    ollama = {
      enable = true;
      host = "0.0.0.0";
      openFirewall = true;
      package = pkgs.ollama-rocm;
      rocmOverrideGfx = "10.3.0";
      environmentVariables = {
        HIP_VISIBLE_DEVICES = "0";
        OLLAMA_CONTEXT_LENGTH = "32000";
        CUDA_VISIBLE_DEVICES = "0";
        OLLAMA_VULKAN = "1";
      };
    };
  };
  # Prevent keyd from starting on boot
  systemd.services.keyd.wantedBy = lib.mkForce [];
}
