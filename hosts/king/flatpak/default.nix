{
  desktop,
  lib,
  ...
}: {
  services.flatpak = {
    update.onActivation = true;
    remotes =
      # Flathub is the default initialized by this flake.
      [
        {
          name = "flathub";
          location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
        }
        {
          name = "cosmic";
          location = "https://apt.pop-os.org/cosmic/cosmic.flatpakrepo";
        }
      ];
    packages =
      [
        {
          appId = "com.stremio.Stremio";
          origin = "flathub";
        }
        {
          appId = "com.rustdesk.RustDesk";
          origin = "flathub";
        }
        {
          appId = "org.prismlauncher.PrismLauncher";
          origin = "flathub";
        }
        {
          appId = "com.usebottles.bottles";
          origin = "flathub";
        }
      ]
      ++ lib.optionals (desktop == "cosmic") [
        {
          appId = "dev.edfloreshz.CosmicTweaks";
          origin = "flathub";
        }
      ];
  };
}
