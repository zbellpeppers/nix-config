# goose home-manager setup (king).
#
# The Top of Mind injected message lives in ./top-of-mind.txt, installed
# at ~/.config/goose/top-of-mind.txt via home.file. Edit the .txt, rebuild
# (nrs), and the ~/.config path is re-pointed at the new file — goose then
# picks it up on the next session (it reads files at startup).
{ ... }:
{
  home.file.".config/goose/top-of-mind.txt".source = ./top-of-mind.txt;
}
