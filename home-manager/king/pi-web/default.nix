# pi-web — web UI for the pi coding agent (github.com/agegr/pi-web).
# HM systemd user service; binds LAN (0.0.0.0:8504), no built-in auth —
# trusted-network posture. Bundles its own pi SDK; unit PATH pins
# node/pi-web/git/coreutils/bash ahead of the system profiles.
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
    # bare-hostname allow-list entry for the pi.bpf.onl reverse proxy
    "PI_WEB_ALLOWED_HOSTS=pi.bpf.onl"
    # durable shell jobs only; native delegate/fusion/attested lanes stay
    # trimmed (delegate/fusion duplicated pi-subagents, removed 2026-12-11;
    # attested never used — 2026-12-12)
    "PI_BG_FEATURES=process"
    # pi-markdown-preview headless browser (probes /usr/bin/chromium* only)
    "PUPPETEER_EXECUTABLE_PATH=${pkgs.vivaldi}/bin/vivaldi"
  ];
in
{
  systemd.user.enable = true;

  # [Install] enables at login; no Restart= — this HM's freeform unit
  # type rejects scalars.
  systemd.user.services = {
    # headless web/API server; --no-open skips browser launch
    pi-web = {
      Install.WantedBy = [ "default.target" ];
      Service = {
        ExecStart = "${pi-web}/bin/pi-web --no-open -H 0.0.0.0 -p 8504";
        Environment = unitEnv;
      };
    };
  };
}
