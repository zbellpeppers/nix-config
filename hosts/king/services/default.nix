{
  config,
  lib,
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

    open-webui = {
      enable = true;
      openFirewall = true;
      port = 8090;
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
  };
  # Prevent keyd from starting on boot
  systemd.services.keyd.wantedBy = lib.mkForce [];
}
