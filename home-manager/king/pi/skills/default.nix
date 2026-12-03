# Pi skills — the files pi reads at startup, deployed to ~/.agents/skills/
# as store symlinks (read-only: edit the repo copy, never the live link).
#
# Two levels (same scheme as the hermes skills module): a top-level dir
# with its own SKILL.md is a flat skill, linked as <name>; a top-level dir
# without one is a category, and its children link as <category>/<name>.
# Pi discovers skill directories recursively, so both forms load.
#
# This module is the SOLE owner of .agents/skills/* home.file keys in the
# pi section, so nothing else may claim them.
{ lib, pkgs, ... }:
let
  skillsDir = ./.;

  skillsTop = lib.attrNames (
    lib.filterAttrs (name: entryType: entryType == "directory") (builtins.readDir skillsDir)
  );
  isSkillDir = dir: (builtins.readDir dir) ? "SKILL.md";
  flatSkillFiles = lib.map (
    name: lib.nameValuePair ".agents/skills/${name}" { source = skillsDir + "/${name}"; }
  ) (lib.filter (name: isSkillDir (skillsDir + "/${name}")) skillsTop);
  categoryFiles =
    cat:
    let
      kids = builtins.readDir (skillsDir + "/${cat}");
    in
    lib.map (
      skill: lib.nameValuePair ".agents/skills/${cat}/${skill}" { source = skillsDir + "/${cat}/${skill}"; }
    ) (lib.attrNames (lib.filterAttrs (name: entryType: entryType == "directory") kids));
  skillFiles =
    flatSkillFiles
    ++ lib.flatten (
      lib.map categoryFiles (lib.filter (name: !isSkillDir (skillsDir + "/${name}")) skillsTop)
    );
in
{
  home.file = lib.listToAttrs skillFiles;
}
