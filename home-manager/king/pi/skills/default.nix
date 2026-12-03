# Pi skills — the files pi reads at startup, deployed to ~/.agents/skills/
# as store symlinks (read-only: edit the repo copy, never the live link).
#
# This module is the SOLE owner of .agents/skills/* home.file keys in the
# pi section, so nothing else may claim them.
{ lib, pkgs, ... }:
let
  skillsDir = ./.;

  # Every immediate subdir with its own SKILL.md is a skill; the whole
  # directory (SKILL.md + references/ etc.) links as .agents/skills/<name>.
  skillDirs = lib.attrNames (
    lib.filterAttrs (name: entryType: entryType == "directory") (builtins.readDir skillsDir)
  );
  skillFiles = lib.map (
    name: lib.nameValuePair ".agents/skills/${name}" { source = skillsDir + "/${name}"; }
  ) (
    lib.filter (name: (builtins.readDir (skillsDir + "/${name}")) ? "SKILL.md") skillDirs
  );
in
{
  home.file = lib.listToAttrs skillFiles;
}
