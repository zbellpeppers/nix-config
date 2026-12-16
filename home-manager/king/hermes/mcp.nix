# Declarative MCP servers for the hermes gateway (services.hermes-agent.mcpServers,
# merged into config.yaml). pi keeps its own fleet (~/.pi/agent/mcp.json from
# ../pi/default.nix) — the two can drift. agenix secrets are read at spawn
# time by the wrapper scripts below, so no secret enters the nix store or
# config.yaml.
{
  lib,
  pkgs,
  modules,
  inputs,
  ...
}: {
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

    opnsense = let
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
        exec ${lib.getExe (pkgs.python3Packages.callPackage modules.opnsense-mcp-server {})} "$@"
      '';
    in {
      command = "${opnsense-mcp}";
    };

    github = let
      # The agenix file holds the raw token (not KEY=value); zachary-owned
      # 0400, gateway runs as zachary.
      github-mcp = pkgs.writeShellScript "github-mcp" ''
        read -r GITHUB_PERSONAL_ACCESS_TOKEN < /run/agenix/github_access_token
        export GITHUB_PERSONAL_ACCESS_TOKEN
        exec ${lib.getExe pkgs.github-mcp-server} "$@"
      '';
    in {
      command = "${github-mcp}";
      args = ["stdio"];
    };

    # NixOS rebuild operations (parity with pi's nix-agent entry — same raw
    # flake package, same sudoers-driven pin). The server spawns bare
    # nix/sudo/nixos-rebuild/systemctl, and hermes overlays the entry env
    # PER KEY over a safe-key baseline (tools/mcp/transport.py
    # _build_safe_env) — so PATH here REPLACES the gateway's curated one:
    # full value required. /run/wrappers/bin first: nix-agent invokes sudo
    # by name and the store sudo in sw/bin has no setuid (broken on the
    # immutable store).
    nix-agent = {
      # Raw flake package (deterministic store path, pi convention) — NOT the
      # module-wrapped systemPackages binary, so the pin the wrapper would
      # bake in must be explicit here. The system module's flake option
      # (hosts/king/ai/default.nix) still drives the sudoers narrowing; keep
      # NIX_AGENT_FLAKE in sync with it.
      command = lib.getExe' inputs.nix-agent.packages.${pkgs.system}.default "nix-agent";
      args = [];
      env = {
        NIX_AGENT_FLAKE = "/home/zachary/nix-config";
        NIX_AGENT_USAGE_LOG = "1";
        PATH = "/run/wrappers/bin:/run/current-system/sw/bin";
      };
    };

    # MoneyMatter — self-hosted finance MCP (pve-main; vhost moneymatter.bpf.onl
    # → 192.168.5.11:8010). OAuth 2.1 PKCE; consent granted 2026-12-16 with
    # finance:read/write, profile:read, offline_access + toolsets {budget-plans,
    # trackers, automations, review} (no finance:delete, no imports/investments
    # etc.). Tokens live in ~/.hermes/mcp-tokens/, not agenix.
    moneymatter = {
      url = "https://moneymatter.bpf.onl/mcp";
      auth = "oauth";
    };

    # ── pi-parity fleet (../pi/mcp/default.nix) ────────────────────────────
    # hermes' mcpServerType has no exposure/toolExposure/description keys:
    # every MCP tool defers behind tool_search regardless, and pi's codemode
    # (script-only) tools map to tools.exclude.

    arxiv = {
      command = lib.getExe (pkgs.python3Packages.callPackage modules.arxiv-mcp-server {});
      # pi demotes reindex to codemode — index rebuild is pure maintenance.
      tools.exclude = [
        "reindex"
      ];
    };

    anki = {
      command = lib.getExe (pkgs.callPackage modules.anki-mcp-server {});
      args = [
        "--stdio"
      ];
      env = {
        # Anki must be running with the Anki-Connect add-on (AnkiWeb code 2055492159)
        ANKI_CONNECT_URL = "http://localhost:8765";
      };
      # pi's codemode set — GUI-driving + note-model administration (22
      # tools) — has no hermes equivalent; excluded to keep them out of the
      # deferred catalog.
      tools.exclude = [
        "guiBrowse"
        "guiSelectCard"
        "guiSelectedNotes"
        "guiAddCards"
        "guiEditNote"
        "guiDeckOverview"
        "guiDeckBrowser"
        "guiCurrentCard"
        "guiShowQuestion"
        "guiShowAnswer"
        "guiUndo"
        "modelNames"
        "modelFieldNames"
        "modelStyling"
        "createModel"
        "updateModelStyling"
        "modelTemplates"
        "updateModelTemplates"
        "addModelField"
        "removeModelField"
        "renameModelField"
        "repositionModelField"
      ];
    };

    trilium = {
      # Trilium's built-in MCP server (desktop app, default port). The
      # Bearer value renders from environmentFiles (/run/agenix/hermes_trilium_env).
      url = "http://127.0.0.1:37840/mcp";
      headers.Authorization = "Bearer \${TRILIUM_API_KEY}";
    };

    kitsune = {
      # Spawns its bridge via sys.executable — no PATH needs.
      command = lib.getExe (pkgs.python3Packages.callPackage modules.kitsune-mcp {});
    };
  };
}
