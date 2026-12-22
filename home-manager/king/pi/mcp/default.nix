# pi MCP fleet: renders the user-level ~/.pi/agent/mcp.json (every server +
# its default exposure) and each project's .pi/mcp.json exposure override
# (mcp/<project>.nix). Project entries override enabled/exposure/toolExposure
# only — command/env/etc. are inherited from the same-named user-level server.
# Imported by pi/default.nix.
{
  lib,
  pkgs,
  modules,
  inputs,
  ...
}: let
  projectOverride = name:
    pkgs.writeText "pi-mcp-${name}.json" (
      builtins.toJSON {
        mcpServers = import (./. + "/${name}.nix");
      }
    );
in {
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
          args = [];
          description = "NixOS rebuild operations: check/build/diff/switch/generations/eval_config/locate_option";
          # pi per-request timeout (default 60s) — synchronous diff/switch/
          # check and cold eval_config exceed it; nix-agent sends no
          # progress notifications, so this is a hard wall. Server-side
          # subprocess timeout is already 1800s (NIX_AGENT_COMMAND_TIMEOUT).
          timeout = 180;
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
          # Default: everything deferred. Projects pin their loop tools
          # direct via their override file (mcp/<project>.nix).
          exposure = "deferred";
        };
        "mcp-nixos" = {
          # Condensed `nix` description via the self-maintained override
          # (modules/mcp-nixos) — the upstream docstring was the fleet's
          # largest single direct-tool cost (~920 tok → ~440).
          command = lib.getExe (pkgs.callPackage modules.mcp-nixos {});
          description = "Query NixOS system configuration, services, and options";
          exposure = "deferred";
        };
        "context7" = {
          command = lib.getExe pkgs.context7-mcp;
          description = "Fetch up-to-date documentation for libraries and frameworks";
          exposure = "deferred";
        };
        "searxng" = {
          command = lib.getExe pkgs.mcp-searxng;
          env = {
            SEARXNG_URL = "https://searxng.bpf.onl";
          };
          # search/web_url_read defer; the three episodic tools stay codemode.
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
          command = lib.getExe (pkgs.python3Packages.callPackage modules.opnsense-mcp-server {});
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
          args = ["stdio"];
          env = {
            # env-format secret; !grep|cut extracts the value (as opnsense)
            GITHUB_PERSONAL_ACCESS_TOKEN = "!grep GITHUB_PERSONAL_ACCESS_TOKEN /run/agenix/github_access_env | cut -d= -f2";
          };
          description = "GitHub repository, issue, PR, and code operations";
          exposure = "deferred";
        };
        "arxiv" = {
          # self-maintained nix package (not in nixpkgs): modules/arxiv-mcp-server
          command = lib.getExe (pkgs.python3Packages.callPackage modules.arxiv-mcp-server {});
          description = "arXiv literature work: search, paper downloads, original-LaTeX section reads, BibTeX export, topic watches";
          exposure = "deferred";
          # index rebuild is pure maintenance — script-only surface
          toolExposure = {
            reindex = "codemode";
          };
        };
        "anki" = {
          # self-maintained nix package (not in nixpkgs): modules/anki-mcp-server
          command = lib.getExe (pkgs.callPackage modules.anki-mcp-server {});
          args = ["--stdio"];
          env = {
            # Anki must be running with the Anki-Connect add-on (AnkiWeb code 2055492159)
            ANKI_CONNECT_URL = "http://localhost:8765";
          };
          description = "Anki flashcards via AnkiConnect: due-card reviews, deck stats, note/card creation (53 tools; needs Anki running)";
          # 53 tools — deferred is mandatory here, auto-recall activates on relevance.
          # GUI-driving (11) + note-model administration (11) are script-only
          # surfaces: codemode keeps them out of context even after activation.
          exposure = "deferred";
          toolExposure = {
            guiBrowse = "codemode";
            guiSelectCard = "codemode";
            guiSelectedNotes = "codemode";
            guiAddCards = "codemode";
            guiEditNote = "codemode";
            guiDeckOverview = "codemode";
            guiDeckBrowser = "codemode";
            guiCurrentCard = "codemode";
            guiShowQuestion = "codemode";
            guiShowAnswer = "codemode";
            guiUndo = "codemode";
            modelNames = "codemode";
            modelFieldNames = "codemode";
            modelStyling = "codemode";
            createModel = "codemode";
            updateModelStyling = "codemode";
            modelTemplates = "codemode";
            updateModelTemplates = "codemode";
            addModelField = "codemode";
            removeModelField = "codemode";
            renameModelField = "codemode";
            repositionModelField = "codemode";
          };
        };
        "trilium" = {
          # triliumnotes.org built-in MCP server (v0.103+, Options → AI/LLM),
          # served by the Trilium desktop app on its default port 37840.
          type = "http";
          url = "http://127.0.0.1:37840/mcp";
          headers = {
            # env-format secret; !command must be the whole value
            Authorization = "!echo Bearer $(grep '^TRILIUM_API_KEY=*** /run/agenix/trilium_api_env | cut -d= -f2)";
          };
          description = "Trilium notes via the built-in MCP server: search/read/create notes (needs Trilium running)";
          exposure = "deferred";
        };
        "moneymatter" = {
          # self-hosted finance MCP (pve-main; vhost moneymatter.bpf.onl).
          # OAuth 2.1 PKCE — pi signs in via `/mcp login moneymatter`; tokens
          # live in ~/.pi/agent/mcp-auth.json.
          url = "https://moneymatter.bpf.onl/mcp";
          description = "MoneyMatter personal finance: budget plans, trackers, automations, review";
          exposure = "deferred";
        };
        "kitsune" = {
          # self-maintained nix package (not in nixpkgs): modules/kitsune-mcp
          # (kitsune-browser PyPI sdist + the kitsune-browser-mcp wrapper's
          # entry points). Spawns its bridge via sys.executable — no PATH needs.
          command = lib.getExe (pkgs.python3Packages.callPackage modules.kitsune-mcp {});
          description = "Kitsune browser automation: drive the user's open Firefox-based browser (FireDragon) via the Kitsune extension — agent works in background tabs, user tabs read-only, handoffs consent-gated";
          exposure = "deferred";
        };
      };
    }
  );

  # Per-project exposure overrides (.pi/ is gitignored in nix-config and
  # College is not a git repo — HM renders both as store symlinks). Pi reads
  # a project's .pi/mcp.json only after project trust is granted.
  home.file."nix-config/.pi/mcp.json".source = projectOverride "mcp-nix-config";
  home.file."College/.pi/mcp.json".source = projectOverride "mcp-college";
}
