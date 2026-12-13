# OpenClaw MCP servers: pi's fleet (home-manager/king/pi/mcp/default.nix)
# mirrored over, plus openclaw's own ai-memory bridge.
#
# Pi-specific `exposure`/`toolExposure` fields do not exist here — openclaw's
# Tool Search / code-mode / tool-policy layer owns tool exposure instead.
# (pi's codemode-only tool families have no openclaw equivalent; left unmapped.)
#
# Known drift from pi's fleet:
# - trilium: skipped. pi reaches it over streamable-HTTP with a bearer
#   header; openclaw renders mcp config statically, so a raw header value
#   would put the agenix secret in the store. Needs a stdio proxy to fit —
#   not built; pi keeps trilium.
# - docker: dropped (pi dropped it too).
#
# Secrets never enter the store: opnsense and github resolve their env at spawn
# time from wrapper scripts reading /run/agenix (the gateway runs as zachary,
# which owns the agenix files). nix-agent's PATH pin mirrors pi's entry —
# pi's transport replaces PATH per key, and the store sudo has no setuid.

{
  config,
  inputs,
  lib,
  pkgs,
  modules,
  ...
}:
let
  aiMemory = inputs.ai-memory.packages.${pkgs.system}.default;
in
{
  programs.openclaw.config.mcp.servers = {
    # Memory tools (memory_query, memory_handoff_*, ...) through the stdio
    # bridge. The bridge resolves its bearer at runtime from
    # ~/.local/share/ai-memory/auth-token (out-of-store symlink to the agenix
    # aim_ key, declared by pi/ai-memory — one declaration site, both agents
    # share it). cwd pins the bridge into the monorepo so session-less MCP
    # calls resolve project scope from the repo's .ai-memory.toml marker.
    # Absolute path on purpose: the spawner does not expand `~` in cwd — a
    # literal `~/nix-config` makes spawn fail with ENOENT on the binary.
    ai-memory = {
      transport = "stdio";
      command = lib.getExe aiMemory;
      args = [
        "mcp-bridge"
        "--no-session-id"
      ];
      cwd = "${config.home.homeDirectory}/nix-config";
      env.AI_MEMORY_SERVER_URL = "http://127.0.0.1:49374";
    };

    # Mirrors pi's entry (home-manager/king/pi/mcp/default.nix): raw flake
    # package, not the module-wrapped systemPackages binary; NIX_AGENT_FLAKE
    # stays in sync with programs.nix-agent.flake (hosts/king/ai/default.nix).
    nix-agent = {
      transport = "stdio";
      command = lib.getExe' inputs.nix-agent.packages.${pkgs.system}.default "nix-agent";
      args = [ ];
      env = {
        NIX_AGENT_FLAKE = "/home/zachary/nix-config";
        NIX_AGENT_USAGE_LOG = "1";
        # The server spawns bare nix/sudo/nixos-rebuild/systemctl. PATH
        # replaces the inherited value per key — full value required.
        # /run/wrappers/bin first: nix-agent invokes sudo by name and the
        # store sudo in sw/bin has no setuid (broken on the immutable store).
        PATH = "/run/wrappers/bin:/run/current-system/sw/bin";
      };
    };

    mcp-nixos = {
      transport = "stdio";
      # Condensed `nix` description via the self-maintained override
      # (modules/mcp-nixos) — same wrapper pi uses.
      command = lib.getExe (pkgs.callPackage modules.mcp-nixos { });
    };

    context7 = {
      transport = "stdio";
      command = lib.getExe pkgs.context7-mcp;
    };

    searxng = {
      transport = "stdio";
      command = lib.getExe pkgs.mcp-searxng;
      env.SEARXNG_URL = "https://searxng.bpf.onl";
    };

    opnsense = {
      # self-maintained nix package (not in nixpkgs): modules/opnsense-mcp-server
      # (python-scope callPackage: explicit-arg nixpkgs style). Read-only;
      # vhost migration finished 2026-12-07. API rides the web server on :8443
      # with a self-signed cert. Wrapper keeps the agenix secrets out of the
      # store (resolved at spawn; gateway runs as zachary, which owns them).
      transport = "stdio";
      command = "${pkgs.writeShellScript "opnsense-mcp" ''
        export OPNSENSE_URL="https://192.168.5.1:8443/api"
        export OPNSENSE_API_KEY="$(${pkgs.gnugrep}/bin/grep '^OPNSENSE_API_KEY=' /run/agenix/opnsense_api | cut -d= -f2-)"
        export OPNSENSE_API_SECRET="$(${pkgs.gnugrep}/bin/grep '^OPNSENSE_API_SECRET=' /run/agenix/opnsense_api | cut -d= -f2-)"
        export OPNSENSE_VERIFY_SSL="false"
        export OPNSENSE_ALLOW_WRITES="false"
        exec ${lib.getExe (pkgs.python3Packages.callPackage modules.opnsense-mcp-server { })} "$@"
      ''}";
    };

    github = {
      transport = "stdio";
      command = "${pkgs.writeShellScript "github-mcp" ''
        export GITHUB_PERSONAL_ACCESS_TOKEN="$(cat /run/agenix/github_access_token)"
        exec ${lib.getExe pkgs.github-mcp-server} stdio "$@"
      ''}";
    };

    arxiv = {
      # self-maintained nix package (not in nixpkgs): modules/arxiv-mcp-server
      transport = "stdio";
      command = lib.getExe (pkgs.python3Packages.callPackage modules.arxiv-mcp-server { });
    };

    anki = {
      # self-maintained nix package (not in nixpkgs): modules/anki-mcp-server
      transport = "stdio";
      command = lib.getExe (pkgs.callPackage modules.anki-mcp-server { });
      args = [ "--stdio" ];
      env = {
        # Anki must be running with the Anki-Connect add-on (AnkiWeb code 2055492159)
        ANKI_CONNECT_URL = "http://localhost:8765";
      };
    };

    kitsune = {
      # self-maintained nix package (not in nixpkgs): modules/kitsune-mcp
      # (kitsune-browser PyPI sdist + the kitsune-browser-mcp wrapper's
      # entry points). Spawns its bridge via sys.executable — no PATH needs.
      transport = "stdio";
      command = lib.getExe (pkgs.python3Packages.callPackage modules.kitsune-mcp { });
    };
  };
}