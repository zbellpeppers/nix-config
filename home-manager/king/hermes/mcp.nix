# Hermes MCP fleet: pi's fleet (king/pi/mcp/default.nix) translated to
# services.hermes-agent.mcpServers (the module merges it into
# settings.mcp_servers). Self-contained HM fragment — imported by
# hermes/default.nix, importable standalone.
#
# Translations from pi:
# - No exposure/toolExposure/description: Hermes registers every discovered
#   tool (filtering is tools.include/exclude only), so pi's deferred/codemode
#   tiering has no equivalent here.
# - Secrets use dollar-brace VAR refs resolved from ~/.hermes/.env at
#   runtime, not pi's `!command` shell resolution. environmentFiles below
#   are cat'd verbatim into .env, so each must be KEY=VALUE format:
#   opnsense_api, context7_api_env, github_access_env
#   (GITHUB_PERSONAL_ACCESS_TOKEN) and trilium_api_env (TRILIUM_API_KEY).
{
  lib,
  pkgs,
  modules,
  inputs,
  ...
}: let
  # Literal ${VAR} for config.yaml, resolved from ~/.hermes/.env.
  ref = name: "$" + "{" + name + "}";
in {
  services.hermes-agent = {
    environmentFiles = [
      "/run/agenix/opnsense_api" # OPNSENSE_API_KEY / OPNSENSE_API_SECRET
      "/run/agenix/github_access_env" # GITHUB_PERSONAL_ACCESS_TOKEN
      "/run/agenix/trilium_api_env" # TRILIUM_API_KEY
      "/run/agenix/context7_api_env" # CONTEXT7_API_KEY
    ];

    mcpServers = {
      "nix-agent" = {
        # Raw flake package, as in pi's fleet — the module-wrapped
        # systemPackages binary bakes its own flake pin; keep
        # NIX_AGENT_FLAKE in sync with programs.nix-agent.flake.
        command = lib.getExe' inputs.nix-agent.packages.${pkgs.system}.default "nix-agent";
        args = [];
        env = {
          NIX_AGENT_FLAKE = "/home/zachary/nix-config";
          NIX_AGENT_USAGE_LOG = "1";
          # The server spawns bare nix/sudo/nixos-rebuild/systemctl.
          # Explicit env overlays the filtered baseline per key, so PATH
          # here replaces it — full value required. /run/wrappers/bin
          # first: the store sudo in sw/bin has no setuid (broken).
          PATH = "/run/wrappers/bin:/run/current-system/sw/bin";
        };
      };
      "mcp-nixos" = {
        # Condensed `nix` description via the self-maintained override.
        command = lib.getExe (pkgs.callPackage modules.mcp-nixos {});
      };
      "context7" = {
        command = lib.getExe pkgs.context7-mcp;
        # Pi passed no key; use the declared context7_api_env secret.
        env.CONTEXT7_API_KEY = ref "CONTEXT7_API_KEY";
      };
      "searxng" = {
        command = lib.getExe pkgs.mcp-searxng;
        env.SEARXNG_URL = "https://searxng.bpf.onl";
      };
      "opnsense" = {
        # self-maintained nix package (not in nixpkgs): modules/opnsense-mcp-server
        command = lib.getExe (pkgs.python3Packages.callPackage modules.opnsense-mcp-server {});
        env = {
          # API rides the web server on :8443; self-signed cert
          OPNSENSE_URL = "https://192.168.5.1:8443/api";
          OPNSENSE_API_KEY = ref "OPNSENSE_API_KEY";
          OPNSENSE_API_SECRET = ref "OPNSENSE_API_SECRET";
          OPNSENSE_VERIFY_SSL = "false";
          # read-only; vhost migration finished 2026-12-07
          OPNSENSE_ALLOW_WRITES = "false";
        };
      };
      "github" = {
        command = lib.getExe pkgs.github-mcp-server;
        args = ["stdio"];
        env.GITHUB_PERSONAL_ACCESS_TOKEN = ref "GITHUB_PERSONAL_ACCESS_TOKEN";
      };
      "arxiv" = {
        # self-maintained nix package (not in nixpkgs): modules/arxiv-mcp-server
        command = lib.getExe (pkgs.python3Packages.callPackage modules.arxiv-mcp-server {});
      };
      "anki" = {
        # self-maintained nix package (not in nixpkgs): modules/anki-mcp-server
        command = lib.getExe (pkgs.callPackage modules.anki-mcp-server {});
        args = ["--stdio"];
        env.ANKI_CONNECT_URL = "http://localhost:8765";
      };
      "trilium" = {
        # Trilium desktop app's built-in MCP server (default port 37840).
        url = "http://127.0.0.1:37840/mcp";
        headers.Authorization = "Bearer " + ref "TRILIUM_API_KEY";
      };
      "moneymatter" = {
        # Self-hosted finance MCP (pve-main; vhost moneymatter.bpf.onl).
        # OAuth 2.1 PKCE — Hermes does the flow natively; first use:
        # `hermes mcp login moneymatter` (tokens in $HERMES_HOME/mcp-tokens/).
        url = "https://moneymatter.bpf.onl/mcp";
        auth = "oauth";
      };
      "kitsune" = {
        # self-maintained nix package (not in nixpkgs): modules/kitsune-mcp
        command = lib.getExe (pkgs.python3Packages.callPackage modules.kitsune-mcp {});
      };
    };
  };
}
