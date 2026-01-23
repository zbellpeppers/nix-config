{...}: {
  xdg.desktopEntries = {
    "dbeaver" = {
      name = "DBeaver";
      exec = "dbeaver";
      icon = "dbeaver";
      terminal = false;
      type = "Application";
      categories = [
        "Development"
      ];
    };
    "vesktop" = {
      name = "Discord";
      exec = "vesktop --proxy-server=192.168.5.1:3128";
      icon = "discord";
    };
    "org.speedcrunch.SpeedCrunch" = {
      name = "Calculator";
      exec = "speedcrunch";
      icon = "org.gnome.Calculator";
    };
    "codium" = {
      name = "Code";
      exec = "codium";
      icon = "code-oss";
      terminal = false;
      type = "Application";
      categories = [
        "Utility"
        "TextEditor"
        "Development"
        "IDE"
      ];
    };
    "codium-url-handler" = {
      name = "VSCodium - URL Handler";
      exec = "codium --open-url %U";
      icon = "vscodium";
      terminal = false;
      type = "Application";
      categories = [
        "Utility"
        "TextEditor"
        "Development"
        "IDE"
      ];
      mimeType = ["x-scheme-handler/vscodium"];
      noDisplay = true;
    };
  };
}
