# openclaw MCP fleet — ported from pi's fleet (home-manager/king/pi/mcp/),
# minus moneymatter (openclaw sets that one up itself: OAuth 2.1 PKCE).
#
# Porting notes vs pi:
# - pi's exposure/toolExposure (direct/deferred/codemode) has no openclaw
#   equivalent; servers pi kept script-only are carried over as
#   toolFilter.exclude instead.
# - pi's `!command` env interpolation has no openclaw equivalent; secrets go
#   through programs.openclaw.environment (agenix file values are read at
#   gateway start) + ${VAR} config substitution. Exception: the opnsense
#   creds are two values inside ONE env-format agenix file, which neither
#   mechanism can split — bash -c wrapper extracts them (pi's grep/cut).
{
  lib,
  pkgs,
  modules,
  inputs,
  ...
}: let
  opnsense-server = pkgs.python3Packages.callPackage modules.opnsense-mcp-server {};
in {
  programs.openclaw = {
    # Raw-token agenix files → gateway env at start (openclawExportEnv cats
    # the file; prefix-strip is a no-op for raw tokens). ${VAR} in the
    # server entries below resolves from this env.
    environment = {
      GITHUB_PERSONAL_ACCESS_TOKEN = "/run/agenix/github_access_token";
      TRILIUM_API_KEY = "/run/agenix/trilium_api_key";
    };

    config.mcp.servers = {
      "nix-agent" = {
        # Raw flake package (deterministic store path, mirroring pi's
        # convention) — NOT the module-wrapped systemPackages binary. Keep
        # NIX_AGENT_FLAKE in sync with the nix-agent module's flake option.
        command = lib.getExe' inputs.nix-agent.packages.${pkgs.system}.default "nix-agent";
        args = [];
        env = {
          NIX_AGENT_FLAKE = "/home/zachary/nix-config";
          NIX_AGENT_USAGE_LOG = "1";
          # Env entries replace the inherited value per key — PATH here is
          # the full value. /run/wrappers/bin first: nix-agent invokes
          # nix/sudo/nixos-rebuild/systemctl by name and the store sudo in
          # sw/bin has no setuid (broken on the immutable store).
          PATH = "/run/wrappers/bin:/run/current-system/sw/bin";
        };
      };

      "mcp-nixos" = {
        # Condensed `nix` description via the self-maintained override
        # (modules/mcp-nixos) — same package pi uses.
        command = lib.getExe (pkgs.callPackage modules.mcp-nixos {});
      };

      "context7" = {
        command = lib.getExe pkgs.context7-mcp;
      };

      "searxng" = {
        command = lib.getExe pkgs.mcp-searxng;
        env = {
          SEARXNG_URL = "https://searxng.bpf.onl";
        };
        # pi kept these three script-only (codemode); no codemode here.
        toolFilter.exclude = [
          "searxng_search_suggestions"
          "searxng_instance_info"
          "reverse_image_search"
        ];
      };

      "opnsense" = {
        # API rides the web server on :8443; self-signed cert. Read-only;
        # vhost migration finished 2026-12-07. The two creds come from one
        # env-format agenix file — extract like pi's `!grep … | cut`.
        command = lib.getExe pkgs.bash;
        args = [
          "-c"
          ''
            set -euo pipefail
            export OPNSENSE_URL="https://192.168.5.1:8443/api"
            export OPNSENSE_VERIFY_SSL="false"
            export OPNSENSE_ALLOW_WRITES="false"
            export OPNSENSE_API_KEY="$(grep API_KEY /run/agenix/opnsense_api | cut -d= -f2)"
            export OPNSENSE_API_SECRET="$(grep API_SECRET /run/agenix/opnsense_api | cut -d= -f2)"
            exec ${lib.escapeShellArg opnsense-server}
          ''
        ];
      };

      "github" = {
        command = lib.getExe pkgs.github-mcp-server;
        args = ["stdio"];
        env = {
          GITHUB_PERSONAL_ACCESS_TOKEN = "\${GITHUB_PERSONAL_ACCESS_TOKEN}";
        };
      };

      "arxiv" = {
        # self-maintained nix package (not in nixpkgs): modules/arxiv-mcp-server
        command = lib.getExe (pkgs.python3Packages.callPackage modules.arxiv-mcp-server {});
        # index rebuild is pure maintenance — pi kept it script-only.
        toolFilter.exclude = ["reindex"];
      };

      "anki" = {
        # self-maintained nix package (not in nixpkgs): modules/anki-mcp-server
        command = lib.getExe (pkgs.callPackage modules.anki-mcp-server {});
        args = ["--stdio"];
        env = {
          # Anki must be running with the Anki-Connect add-on (AnkiWeb code 2055492159)
          ANKI_CONNECT_URL = "http://localhost:8765";
        };
        # 53 tools. pi kept GUI-driving (11) + note-model administration
        # (11) script-only; no codemode here, so they're excluded outright.
        toolFilter.exclude = [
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

      "trilium" = {
        # triliumnotes.org built-in MCP server (v0.103+, Options → AI/LLM),
        # served by the Trilium desktop app on its default port 37840.
        transport = "streamable-http";
        url = "http://127.0.0.1:37840/mcp";
        headers = {
          Authorization = "Bearer \${TRILIUM_API_KEY}";
        };
      };

      "kitsune" = {
        # self-maintained nix package (not in nixpkgs): modules/kitsune-mcp
        # (kitsune-browser PyPI sdist + the kitsune-browser-mcp wrapper's
        # entry points). Spawns its bridge via sys.executable — no PATH needs.
        command = lib.getExe (pkgs.python3Packages.callPackage modules.kitsune-mcp {});
      };
    };
  };
}
