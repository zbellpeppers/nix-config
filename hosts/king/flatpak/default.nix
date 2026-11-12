{ desktop, ... }: {
  services.flatpak = {
    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
    packages = [
      {
        appId = "com.stremio.Stremio";
        origin = "flathub";
      }
      "com.rustdesk.RustDesk"
      "org.prismlauncher.PrismLauncher"
      "com.usebottles.bottles"
    ]
    ++ (if desktop == "cosmic" then [ "dev.edfloreshz.CosmicTweaks" ] else [ ]);
  };
}
