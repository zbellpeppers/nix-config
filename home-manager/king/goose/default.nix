# goose home-manager setup (king).
#
# Files installed under ~/.config/goose/ via home.file (each is a symlink
# into the store, re-pointed on rebuild):
#   ./top-of-mind.txt  -> ~/.config/goose/top-of-mind.txt
#     Injected as the "Top of Mind" message via GOOSE_MOIM_MESSAGE_FILE
#     (see hosts/king/environment/default.nix). Edit the .txt, rebuild
#     (nrs), and goose picks up the updated content on the next session.
#   ./system.md  -> ~/.config/goose/prompts/system.md
#     Goose's system prompt. Edit ./system.md, rebuild (nrs), and the
#     next goose session gets the new prompt (it reads files at startup).
{ ... }:
{
  home.file.".config/goose/top-of-mind.txt".source = ./top-of-mind.txt;
  home.file.".config/goose/prompts/system.md".source = ./system.md;
}
