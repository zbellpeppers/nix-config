# OpenClaw MCP servers: pi's fleet (generated in home-manager/king/pi/default.nix)
# copied over, plus openclaw's own ai-memory bridge.
#
# Pi-specific `exposure`/`toolExposure` fields do not exist here — openclaw's
# Tool Search / code-mode / tool-policy layer owns tool exposure instead.
#
# Secrets never enter the store: opnsense and github resolve their env at spawn
# time from wrapper scripts reading /run/agenix (same pattern as pi's nix-agent
# wrapper; the gateway runs as zachary, which owns the agenix files).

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
    # aim_ key). cwd pins the bridge into the monorepo so session-less MCP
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

    mcp-nixos = {
      command = lib.getExe pkgs.mcp-nixos;
    };

    nix-agent = {
      # wrapper resolves `sudo` to the setuid /run/wrappers/bin copy (the
      # store sudo is not setuid-capable) — required by the
      # privilegedAutomation rules in hosts/king/ai/nix-agent.nix.
      # /bin/<name> string form: the config option is typed string, so the
      # writeShellScript derivation itself won't coerce.
      command =
        "${
          pkgs.writeShellScript "nix-agent-mcp" ''
            export PATH=/run/wrappers/bin:$PATH
            exec /run/current-system/sw/bin/nix-agent "$@"
          ''
        }/bin/nix-agent-mcp";
    };

    context7 = {
      command = lib.getExe pkgs.context7-mcp;
    };

    codebase-memory = {
      command = lib.getExe pkgs.codebase-memory-mcp;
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
      env.SEARXNG_URL = "https://searxng.bpf.onl";
    };

    opnsense = {
      # self-maintained nix package (not in nixpkgs): modules/opnsense-mcp-server
      # (python-scope callPackage: explicit-arg nixpkgs style). Read-only;
      # vhost migration finished 2026-12-07. API rides the web server on :8443
      # with a self-signed cert. Wrapper keeps the agenix secrets out of the
      # store (resolved at spawn; gateway runs as zachary, which owns them).
      command =
        "${
          pkgs.writeShellScript "opnsense-mcp" ''
            export OPNSENSE_URL="https://192.168.5.1:8443/api"
            export OPNSENSE_API_KEY="$(${pkgs.gnugrep}/bin/grep '^OPNSENSE_API_KEY=' /run/agenix/opnsense_api | cut -d= -f2-)"
            export OPNSENSE_API_SECRET="$(${pkgs.gnugrep}/bin/grep '^OPNSENSE_API_SECRET=' /run/agenix/opnsense_api | cut -d= -f2-)"
            export OPNSENSE_VERIFY_SSL="false"
            export OPNSENSE_ALLOW_WRITES="false"
            exec ${lib.getExe (pkgs.python3Packages.callPackage modules.opnsense-mcp-server { })} "$@"
          ''
        }/bin/opnsense-mcp";
    };

    github = {
      command =
        "${
          pkgs.writeShellScript "github-mcp" ''
            export GITHUB_PERSONAL_ACCESS_TOKEN="$(cat /run/agenix/github_access_token)"
            exec ${lib.getExe pkgs.github-mcp-server} stdio "$@"
          ''
        }/bin/github-mcp";
    };
  };
}