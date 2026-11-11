{ ... }: {
  age = {
    identityPaths = [ "/home/zachary/.ssh/id_ed25519" ];
    secrets = {
      github_access_token = {
        file = ../../../secrets/github_access_token.age;
        owner = "zachary";
        mode = "0400";
      };
    };
  };
}
