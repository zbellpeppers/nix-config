{...}: {
  age = {
    secrets = {
      syncthing_pass = {
        file = ../../../secrets/syncthing_pass.age;
        owner = "syncthing";
      };
    };
    identityPaths = [
      "/home/zachary/.ssh/id_ed25519"
      "/etc/ssh/ssh_host_ed25519_key"
    ];
  };
}
