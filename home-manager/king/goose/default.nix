# goose home-manager setup (king).
#
# Files installed under ~/.config/goose/ via home.file (each is a symlink
# into the store, re-pointed on rebuild):
#   ./prompts/top-of-mind.txt  -> ~/.config/goose/top-of-mind.txt
#     Injected as the "Top of Mind" message via GOOSE_MOIM_MESSAGE_FILE
#     (see hosts/king/environment/default.nix). Edit the .txt, rebuild
#     (nrs), and goose picks up the updated content on the next session.
#   ./system.md  -> ~/.config/goose/prompts/system.md
#     Goose's system prompt. Edit ./system.md, rebuild (nrs), and the
#     next goose session gets the new prompt (it reads files at startup).
#
# Agent Skills
# (https://goose-docs.ai/docs/guides/context-engineering/using-skills)
# installed under ~/.agents/skills/ - the "agents" standard location goose
# discovers at session start:
#   ./skills/<name>/  ->  ~/.agents/skills/<name>/
#     Each skill is a directory holding SKILL.md (YAML frontmatter with
#     `name` and `description`, then the instructions) plus any supporting
#     files (scripts, templates). To add a skill: create ./skills/<name>/
#     with a SKILL.md here and rebuild (nrs). Skills are auto-discovered
#     from this directory - no nix changes needed per skill.
{
  lib,
  ...
}:
let
  skillsDir = ./skills;
  skillNames = builtins.attrNames (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir skillsDir)
  );
in
{
  home.file = {
    ".config/goose/top-of-mind.txt".source = ./prompts/top-of-mind.txt;
    ".config/goose/prompts/system.md".source = ./prompts/system.md;
  }
  # One home.file entry per skill: symlink the whole skill directory.
  // lib.listToAttrs (lib.map (name: {
    name = ".agents/skills/${name}";
    value.source = "${skillsDir}/${name}";
  }) skillNames);
}
