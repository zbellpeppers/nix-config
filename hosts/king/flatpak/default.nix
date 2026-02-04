{...}: {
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
      "me.proton.Mail"
      "org.prismlauncher.PrismLauncher"
      "com.usebottles.bottles"
    ];
  };
}
