# Daily restic backup of selected paths to the TrueNAS NFS share at /mnt/nfs.
#
# Runs as root (module default) so it can read the root-owned ai-memory
# StateDirectory as well as the user's Desktop. The repo is a plain directory
# on the NAS — no daemon on the TrueNAS side; restore with `restic` anywhere
# the share is mounted plus the agenix password.
{ ... }:
{
  services.restic.backups.king = {
    paths = [
      "/var/lib/ai-memory"
      "/home/zachary/Desktop/All"
      "/home/zachary/College"
    ];

    # restic has no file:// scheme — local repos are plain paths or local:.
    repository = "local:/mnt/nfs/backup/king-restic";
    passwordFile = "/run/agenix/restic_backup_password";
    # Seed the repo on first run rather than requiring a manual `restic init`.
    initialize = true;

    timerConfig = {
      OnCalendar = "03:30";
      # Catch up once if the box was off/asleep at the scheduled time.
      Persistent = true;
      RandomizedDelaySec = "20m";
    };

    # Guard: if the NAS is not mounted, /mnt/nfs is an empty local dir and
    # restic would "succeed" backing up into the void. Abort the run instead
    # (non-zero prepare => preStart fails => backup never starts). The `&&`
    # means ai-memory is only stopped once the mount is confirmed present.
    #
    # Guard uses the mount UNIT, not `mountpoint(1)`: the service's PATH has
    # no util-linux, so `mountpoint` is not found (exit 127 — hit in testing);
    # systemctl IS on the PATH.
    #
    # ai-memory is stopped around the backup so the SQLite/git snapshot is
    # consistent; backupCleanupCommand restarts it via ExecStopPost, which
    # systemd guarantees runs even when ExecStart fails (systemd.service(5)).
    backupPrepareCommand = ''
      systemctl is-active --quiet mnt-nfs.mount && systemctl stop ai-memory.service
    '';
    backupCleanupCommand = "systemctl start ai-memory.service";

    # Retention: 3 daily, 3 weekly, 1 monthly, 1 yearly. restic has no
    # half-yearly bucket, so the ~6-month tier is not expressed here (would
    # need snapshot tagging); monthly+yearly bracket the gap.
    pruneOpts = [
      "--keep-daily 3"
      "--keep-weekly 3"
      "--keep-monthly 1"
      "--keep-yearly 1"
    ];
  };

  # Order the backup after the NFS mount so a slow/late mount is waited for
  # rather than tripping the mountpoint guard. `after` lists merge across
  # modules, so the restic module's network-online ordering is preserved.
  systemd.services."restic-backups-king".after = [ "mnt-nfs.mount" ];
}
