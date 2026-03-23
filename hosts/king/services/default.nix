{config, ...}: {
  services = {
    syncthing = {
      enable = true;
      openDefaultPorts = true;
      settings = {
        user = "zachary";
      };
      guiPasswordFile = config.age.secrets.syncthing_pass.path;
      relay.enable = true;
    };

    open-webui = {
      enable = true;
      openFirewall = true;
      port = 8090;
    };
  };
}
