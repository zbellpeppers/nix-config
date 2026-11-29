{ ... }:
{
  # Global environment variables for the user session.
  environment.sessionVariables = {
    # Top of Mind: goose injects the file's contents into every turn.
    # The file lives in home-manager (home.file) at
    # ~/.config/goose/top-of-mind.txt, managed by
    # home-manager/king/goose/prompts/top-of-mind.txt. Edit that .txt, rebuild
    # (nrs), and the path is re-pointed at the updated content — the next
    # goose session picks it up.
    GOOSE_MOIM_MESSAGE_FILE = "/home/zachary/.config/goose/top-of-mind.txt";
  };
}
