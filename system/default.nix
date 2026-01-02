{lib, ...}: {
  imports = [
    ./audio
    ./fonts
    ./network
    ./nix
    ./packages
    ./printer
    ./programs
    ./services
  ];
  options = {
    mySystem = {
      username = lib.mkOption {
        type = lib.types.str;
        description = "The username of the main user on this machine";
      };
    };
  };
}
