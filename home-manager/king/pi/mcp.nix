# pi MCP config: hand-maintained ~/.pi/agent/mcp.json; lib.getExe keeps
# paths fresh. Imported by pi/default.nix.
{
  lib,
  pkgs,
  modules,
  inputs,
  ...
}:
{
  home.file.".pi/agent/mcp.json".source = pkgs.writeText "pi-mcp.json" (
    builtins.toJSON {
      mcpServers = {
        "nix-agent" = {
          # Raw flake package (deterministic store path, per this file's
          # convention) — NOT the module-wrapped systemPackages binary, so
          # the pin the wrapper would bake in must be explicit here. The
          # module's flake option still drives the sudoers narrowing; keep
          # NIX_AGENT_FLAKE in sync with it.
          command = lib.getExe' inputs.nix-agent.packages.${pkgs.system}.default "nix-agent";
          args = [ ];
          description = "NixOS rebuild operations: check/build/diff/switch/generations/eval_config/locate_option";
          env = {
            NIX_AGENT_FLAKE = "/home/zachary/nix-config";
            NIX_AGENT_USAGE_LOG = "1";
            # The server spawns bare nix/sudo/nixos-rebuild/systemctl. pi's
            # transport merges entry env OVER the inherited env per key, so
            # PATH here REPLACES it — full value required. /run/wrappers/bin
            # first: nix-agent invokes sudo by name and the store sudo in
            # sw/bin has no setuid (broken on the immutable store).
            PATH = "/run/wrappers/bin:/run/current-system/sw/bin";
          };
          exposure = "deferred";
          # Tiered like github's entry: the mandatory eval→diff→switch loop
          # stays direct (no discovery/codemode friction on every change);
          # the episodic tools (check ladder, standalone build, rollback,
          # locate_option) stay deferred — auto-recall activates them on
          # relevance.
          toolExposure = {
            eval_config = "direct";
            diff = "direct";
            switch = "direct";
          };
        };
        "mcp-nixos" = {
          command = lib.getExe pkgs.mcp-nixos;
          description = "Query NixOS system configuration, services, and options";
          exposure = "deferred";
        };
        "context7" = {
          command = lib.getExe pkgs.context7-mcp;
          description = "Fetch up-to-date documentation for libraries and frameworks";
          exposure = "deferred";
        };
        "codebase-memory" = {
          command = lib.getExe pkgs.codebase-memory-mcp;
          description = "Persistent memory and code graph analysis for codebases";
          exposure = "codemode";
        };
        "docker" = {
          # not in nixpkgs — npx fetches at spawn; absolute path
          command = "${pkgs.nodejs}/bin/npx";
          args = [
            "-y"
            "@hypnosis/docker-mcp-server"
          ];
          description = "Docker container, image, and log management via the user-mode socket";
        };
        "searxng" = {
          command = lib.getExe pkgs.mcp-searxng;
          env = {
            SEARXNG_URL = "https://searxng.bpf.onl";
          };
          exposure = "direct";
          toolExposure = {
            searxng_search_suggestions = "codemode";
            searxng_instance_info = "codemode";
            reverse_image_search = "codemode";
          };
          description = "Metasearch the web via a self-hosted SearXNG instance";
        };
        "opnsense" = {
          # self-maintained nix package (not in nixpkgs): modules/opnsense-mcp-server
          # (python-scope callPackage: explicit-arg nixpkgs style)
          command = lib.getExe (pkgs.python3Packages.callPackage modules.opnsense-mcp-server { });
          env = {
            # API rides the web server on :8443; self-signed cert
            OPNSENSE_URL = "https://192.168.5.1:8443/api";
            OPNSENSE_API_KEY = "!grep API_KEY /run/agenix/opnsense_api | cut -d= -f2";
            OPNSENSE_API_SECRET = "!grep API_SECRET /run/agenix/opnsense_api | cut -d= -f2";
            OPNSENSE_VERIFY_SSL = "false";
            # read-only; vhost migration finished 2026-12-07
            OPNSENSE_ALLOW_WRITES = "false";
          };
          exposure = "deferred";
          description = "Manage the OPNsense router via REST API: 81 tools across system, firewall, network, DNS, DHCP, VPN, services, diagnostics; read-only by default, reboot/halt/firmware endpoints hard-blocked";
        };
        "github" = {
          command = lib.getExe pkgs.github-mcp-server;
          args = [ "stdio" ];
          # deferred; the search→read loop pinned direct to skip discovery
          exposure = "deferred";
          toolExposure = {
            search_issues = "direct";
            issue_read = "direct";
            search_pull_requests = "deferred";
            search_repositories = "deferred";
            pull_request_read = "deferred";
          };
          env = {
            GITHUB_PERSONAL_ACCESS_TOKEN = "!cat /run/agenix/github_access_token";
          };
          description = "GitHub repository, issue, PR, and code operations";
        };
      };
    }
  );
}
