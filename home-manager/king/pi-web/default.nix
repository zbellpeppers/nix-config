# pi-web — web UI for the Pi coding agent (https://github.com/agegr/pi-web).
#
# Topology:
#   * Runs as a systemd *user* service (`pi-web`) via home-manager, same
#     pattern as the openclaw-gateway user service.
#   * Binds the LAN (0.0.0.0:8504) with no built-in auth — trusted
#     private-network posture, same as the openclaw dashboard. The CLI
#     prints a warning on each start about the read-only install and
#     recommends PI_WEB_PASSWORD + HTTPS for anything more exposed.
#   * pi-web runs the pi agent in-process: the @earendil-works/pi-coding-agent
#     SDK is bundled in its own node_modules, so no pi CLI or SDK on PATH
#     is needed — just nodejs (the bin wrapper execs it), git (the app
#     reads project files and diffs), and coreutils/bash, which pi's own
#     bash resolvers (e.g. the `!cat /run/agenix/…` apiKey resolver in
#     models.json) shell out to. The unit PATH is the makeBinPath
#     below (the pins) followed by the system and home-manager user
#     profiles, so the agent sees the same tools as a normal login — with
#     the pinned node/pi-web/git/coreutils/bash still winning wherever
#     names collide.
{
  lib,
  pkgs,
  ...
}:

let
  pi-web = pkgs.callPackage ../../../modules/pi-web/pi-web.nix { };
  unitEnv = [
    "PATH=${
      lib.makeBinPath [
        pkgs.nodejs
        pi-web
        pkgs.git
        pkgs.coreutils
        pkgs.bash
      ]
    }:/run/current-system/sw/bin:/etc/profiles/per-user/zachary/bin"
    # Local-network-only reverse proxy (pi.bpf.onl) — exact Host-header
    # allow-list entry. PI_WEB_ALLOWED_HOSTS entries are normalized to
    # bare hostname (port stripped, lowercased, trailing dot stripped), so
    # no scheme or port. localhost/.localhost/IP access is already allowed
    # automatically, so this entry only adds the proxy hostname.
    "PI_WEB_ALLOWED_HOSTS=pi.bpf.onl"
    # pi-background-tasks: keep only durable background shell jobs
    # (+ attested local runs); delegate/fusion duplicate pi-subagents
    # and the ambient Anthropic attribution lane is inert on radiance.
    "PI_BG_FEATURES=process,attested"
  ];
in
{
  systemd.user.enable = true;

  # HM writes [Unit]/[Service] from the declared options; the [Install]
  # section is what makes the unit enable at login (same pattern as
  # openclaw-gateway). No Restart=: this HM revision's freeform unit
  # type only accepts nested attrsets, not scalars.
  systemd.user.services = {
    # The CLI is the long-running web/API server (it also has management
    # subcommands: version/status/stop/open/update). --no-open stops it
    # opening a browser — this is a headless service.
    pi-web = {
      Install.WantedBy = [ "default.target" ];
      Service = {
        ExecStart = "${pi-web}/bin/pi-web --no-open -H 0.0.0.0 -p 8504";
        Environment = unitEnv;
      };
    };
  };
}
