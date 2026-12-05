{ pkgs, ... }: {
  # Git configuration
  programs.git = {
    enable = true;
    lfs.enable = true;

    settings = {
      user.name = "zbellpeppers";
      user.email = "zbellpeppers@pm.me";
      aliases = {
        co = "checkout";
        br = "branch";
        ci = "commit";
        st = "status";
        unstage = "reset HEAD --";
        last = "log -1 HEAD";
      };
      gpg = {
        format = "openpgp";
        ssh = {
          allowedSignersFile = "/etc/ssh/allowed_signers";
        };
      };
      core = {
        editor = "zeditor";
        autocrlf = "input";
      };
      color = {
        ui = "auto";
      };
      pull = {
        rebase = false;
      };
      push = {
        default = "simple";
        # QoL for new remotes/branches: `git push` sets upstream automatically.
        autoSetupRemote = true;
      };
      # GitHub-centric: clone/fetch own repos over SSH even when given HTTPS
      # URLs. Scoped to zbellpeppers/* only — a global insteadOf would break
      # anonymous HTTPS clones of third-party repos (no key auth for those).
      url = {
        "ssh://git@github.com/zbellpeppers/".insteadOf =
          "https://github.com/zbellpeppers/";
      };
      init = {
        defaultBranch = "main";
      };
    };

    # Signing Configuration
    signing = {
      key = "28388D9F629076A7";
      signByDefault = true;
      signer = "${pkgs.gnupg}/bin/gpg2"; # Explicit path for NixOS
    };
  };
}
