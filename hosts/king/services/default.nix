{ config, lib, ... }:
{
  services = {
    # Web UI for the pi coding agent. Loopback-only; reach it over
    # Tailscale or an SSH tunnel. Runs as a user service so it reads
    # ~/.pi/agent (sessions, models, MCP config).
    pi-web = {
      enable = true;
      basePaths = [ config.users.users.zachary.home ];
    };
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
