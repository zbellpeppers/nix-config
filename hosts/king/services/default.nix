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
      };
    };
  };
  # Prevent keyd from starting on boot
  systemd.services.keyd.wantedBy = lib.mkForce [];
}
