{ config, lib, ... }:
{
  services = {
    # syncthing = {
    #   enable = true;
    #   openDefaultPorts = true;
    #   settings = {
    #     user = "zachary";
    #   };
    #   guiPasswordFile = config.age.secrets.syncthing_pass.path;
    #   relay.enable = true;
    # };

    keyd = {
      enable = true;
      keyboards = {
        default = {
          ids = [ "*" ];
          settings = {
            main = {
              space = "macro2(0, 0, space)";
            };
          };
        };
      };
    };

    rsshub = {
      enable = true;
    };

    miniflux = {
      enable = true;
      adminCredentialsFile = config.age.secrets.miniflux_admin.path;
    };
  };
  # Prevent keyd from starting on boot
  systemd.services.keyd.wantedBy = lib.mkForce [ ];
}
