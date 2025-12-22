{ pkgs, ... }:
{
  # Git configuration
  programs.git = {
    enable = true;

    settings = {
      user.name = "zbellpeppers";
      user.email = "codeberg@hide.bpf.onl";
      aliases = {
        co = "checkout";
        br = "branch";
        ci = "commit";
        st = "status";
        unstage = "reset HEAD --";
        last = "log -1 HEAD";
        visual = "!gitk";
      };
      gpg = {
        format = "openpgp";
        ssh = {
          allowedSignersFile = "/etc/ssh/allowed_signers";
        };
      };
      core = {
        editor = "codium";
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
      };
      init = {
        defaultBranch = "main";
      };
    };

    # Signing Configuration
    signing = {
      key = "3772905C35439FCF4471E318CF9D06FF02E4CD13";
      signByDefault = true;
      signer = "${pkgs.gnupg}/bin/gpg2"; # Explicit path for NixOS
    };
  };
}
