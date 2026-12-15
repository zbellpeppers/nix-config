{ config, ... }: {
  services.anki-sync-server = {
    enable = true;
    address = "0.0.0.0";
    openFirewall = true;
    baseDirectory = "/var/lib/anki-sync";
    users = [
      {
        username = "zachary";
        passwordFile = config.age.secrets.anki_sync_password.path;
      }
    ];
  };

  # The module's DynamicUser only chowns its own StateDirectory; declare ours
  # so systemd creates and chowns /var/lib/anki-sync for the service user.
  systemd.services.anki-sync-server.serviceConfig.StateDirectory = [ "anki-sync" ];
}