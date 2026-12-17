# OpenClaw gateway — bare-bones bring-up. Local-only (loopback), token
# auth via the agenix-rendered OPENCLAW_GATEWAY_TOKEN. Model providers,
# MCP fleet, and skills are later iterations.
{inputs, ...}: {
  imports = [inputs.nix-openclaw.homeManagerModules.openclaw];

  # The upstream module renders the unit WITHOUT an [Install] section, so
  # home-manager never creates the default.target.wants symlink and the
  # gateway stays inactive (dead) after activation. Enablement lives in
  # Install.WantedBy (home-manager modules/systemd.nix).
  systemd.user.services.openclaw-gateway.Install.WantedBy = ["default.target"];

  programs.openclaw = {
    enable = true;

    # Values pointing at files are read at runtime (no _FILE suffix needed).
    environment.OPENCLAW_GATEWAY_TOKEN = "/run/agenix/openclaw_gateway_token";

    config.gateway = {
      mode = "local";
      bind = "loopback";
      auth = {
        mode = "token";
        token = {
          source = "env";
          provider = "default";
          id = "OPENCLAW_GATEWAY_TOKEN";
        };
      };
    };
  };
}
