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
  };
}
