{ ... }:
{
  environment.sessionVariables = {
    # goose's Top of Mind file, injected into every turn. Managed in
    # home-manager/king/goose/prompts/top-of-mind.txt (home.file) — edit there.
    GOOSE_MOIM_MESSAGE_FILE = "/home/zachary/.config/goose/top-of-mind.txt";
  };
}
