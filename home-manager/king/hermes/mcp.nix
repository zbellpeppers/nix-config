# Declarative MCP servers for the hermes gateway — merged into config.yaml's
# mcp_servers by the hermes-agent HM module (services.hermes-agent.mcpServers).
#
# Mirrors the pi fleet's mcp.json (../pi/default.nix); the two can drift.
# Schema differences from pi:
# - pi's exposure/toolExposure has no hermes equivalent; rarely-needed tools
#   are hidden with tools.exclude instead.
# - pi's `!cmd` secret prefix has no hermes equivalent; agenix secrets are
#   read at spawn time by the wrapper scripts below, so no secret enters
#   the nix store or config.yaml.
{ lib, pkgs, modules, ... }:
{
  services.hermes-agent.mcpServers = {
    # Long-term memory. \${...} is hermes' connect-time env rendering, NOT
    # Nix interpolation — AI_MEMORY_TOKEN comes from environmentFiles
    # (/run/agenix/hermes_env) in the gateway's process environment.
    # PARKED (2026-12-08): the sealed token is stale — server answers 401.
    # /run/agenix/ai_memory_pi_key was verified working (HTTP 200); fix is
    # re-sealing hermes_env.age with a valid token (pi's or a new
    # aim_hermes key) once the attribution question is settled.
    ai-memory = {
      url = "http://127.0.0.1:49374/mcp";
      headers.Authorization = "Bearer \${AI_MEMORY_TOKEN}";
    };

    "mcp-nixos" = {
      command = lib.getExe pkgs.mcp-nixos;
    };

    nix-agent = {
      # installed system-wide by the nix-agent NixOS module
      # (hosts/king/ai/nix-agent.nix); NIX_AGENT_FLAKE pinned there too
      command = "/run/current-system/sw/bin/nix-agent";
    };

    context7 = {
      command = lib.getExe pkgs.context7-mcp;
    };

    docker = {
      # not in nixpkgs — npx fetches at spawn; absolute path
      command = "${pkgs.nodejs}/bin/npx";
      args = [
        "-y"
        "@hypnosis/docker-mcp-server"
      ];
    };

    searxng = {
      command = lib.getExe pkgs.mcp-searxng;
      env = {
        SEARXNG_URL = "https://searxng.bpf.onl";
      };
      # Meta tools are rarely needed (pi pins them to codemode; hermes has
      # no exposure tiers, so hide them outright).
      tools.exclude = [
        "searxng_search_suggestions"
        "searxng_instance_info"
      ];
    };

    opnsense =
      let
        # Self-maintained package (modules/opnsense-mcp-server), python-scope
        # callPackage. The agenix file is zachary-owned 0400 and the gateway
        # runs as zachary, so the wrapper reads the keys at spawn time —
        # pi does the same via its `!cmd` env prefix. Pure bash builtins
        # (read/case, no grep/cut), so the script needs no PATH.
        opnsense-mcp = pkgs.writeShellScript "opnsense-mcp" ''
          # API rides the web server on :8443; self-signed cert
          export OPNSENSE_URL="https://192.168.5.1:8443/api"
          # read-only; vhost migration finished 2026-12-07
          export OPNSENSE_ALLOW_WRITES=false
          export OPNSENSE_VERIFY_SSL=false
          while IFS='=' read -r key value || [ -n "$key" ]; do
            case "$key" in
              OPNSENSE_API_KEY) export OPNSENSE_API_KEY="$value" ;;
              OPNSENSE_API_SECRET) export OPNSENSE_API_SECRET="$value" ;;
            esac
          done < /run/agenix/opnsense_api
          exec ${lib.getExe (pkgs.python3Packages.callPackage modules.opnsense-mcp-server { })} "$@"
        '';
      in
      {
        # writeShellScript yields a file derivation; interpolate to its path.
        command = "${opnsense-mcp}";
      };

    github =
      let
        # The agenix file holds the raw token (pi: `!cat`); zachary-owned
        # 0400, gateway runs as zachary.
        github-mcp = pkgs.writeShellScript "github-mcp" ''
          read -r GITHUB_PERSONAL_ACCESS_TOKEN < /run/agenix/github_access_token
          export GITHUB_PERSONAL_ACCESS_TOKEN
          exec ${lib.getExe pkgs.github-mcp-server} "$@"
        '';
      in
      {
        command = "${github-mcp}";
        args = [ "stdio" ];
      };
  };
}