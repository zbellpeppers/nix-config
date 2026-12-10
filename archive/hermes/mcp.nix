# Declarative MCP servers for the hermes gateway (services.hermes-agent.mcpServers,
# merged into config.yaml). pi keeps its own fleet (~/.pi/agent/mcp.json from
# ../pi/default.nix) — the two can drift. agenix secrets are read at spawn
# time by the wrapper scripts below, so no secret enters the nix store or
# config.yaml.
{ lib, pkgs, modules, ... }:
{
  services.hermes-agent.mcpServers = {
    # \${...} is hermes' connect-time env rendering, NOT Nix interpolation —
    # AI_MEMORY_TOKEN comes from environmentFiles (/run/agenix/hermes_env).
    ai-memory = {
      url = "http://127.0.0.1:49374/mcp";
      headers.Authorization = "Bearer \${AI_MEMORY_TOKEN}";
    };

    "mcp-nixos" = {
      command = lib.getExe pkgs.mcp-nixos;
    };

    nix-agent = {
      # Installed system-wide by the nix-agent NixOS module
      # (hosts/king/ai/nix-agent.nix). The gateway's curated PATH lacks
      # /run/wrappers/bin, so bare `sudo -n` (what the privileged tools
      # invoke) would land on the store binary, which can never be setuid —
      # prepend the wrappers dir so the setuid wrapper wins (NOPASSWD rules
      # still scope it).
      command = "${pkgs.writeShellScript "nix-agent-mcp" ''
        export PATH="/run/wrappers/bin:$PATH"
        exec /run/current-system/sw/bin/nix-agent "$@"
      ''}";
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
      # Suggestions are rarely needed; hermes has no exposure tiers, so hide
      # them outright. instance_info stays exposed: it's the engine/category
      # discovery path, and web_url_read can't reach the instance (private
      # address).
      tools.exclude = [
        "searxng_search_suggestions"
      ];
    };

    opnsense =
      let
        # Self-maintained package, python-scope callPackage. The agenix file
        # is zachary-owned 0400 and the gateway runs as zachary, so the
        # wrapper reads the keys at spawn time. Pure bash builtins (no
        # grep/cut), so the script needs no PATH.
        opnsense-mcp = pkgs.writeShellScript "opnsense-mcp" ''
          # self-signed cert → VERIFY_SSL=false below
          export OPNSENSE_URL="https://192.168.5.1:8443/api"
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
        command = "${opnsense-mcp}";
      };

    github =
      let
        # The agenix file holds the raw token (not KEY=value); zachary-owned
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