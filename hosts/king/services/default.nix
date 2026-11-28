{ lib, ... }:
{
  imports = [
    # Hindsight long-term memory (PostgreSQL + pgvector + hindsight-api);
    # lives with the hermes home module for co-location.
    ../../../home-manager/king/hermes/hindsight.nix
  ];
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
  };
  # Prevent keyd from starting on boot
  systemd.services.keyd.wantedBy = lib.mkForce [ ];
}
