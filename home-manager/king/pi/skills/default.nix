# Pi skills → ~/.pi/agent/skills/ store symlinks (read-only: edit the repo copy).
# Dir with SKILL.md → <name>; dir without → category, children → <category>/<name>.
# Pi discovers recursively. This module solely owns the .pi/agent/skills/* keys.
# (~/.agents/skills, the AgentSkills standard dir, stays free for other agents.)
{ lib, pkgs, ... }:
let
  skillsDir = ./.;

  skillsTop = lib.attrNames (
    lib.filterAttrs (name: entryType: entryType == "directory") (builtins.readDir skillsDir)
  );
  isSkillDir = dir: (builtins.readDir dir) ? "SKILL.md";
  flatSkillFiles = lib.map (
    name: lib.nameValuePair ".pi/agent/skills/${name}" { source = skillsDir + "/${name}"; }
  ) (lib.filter (name: isSkillDir (skillsDir + "/${name}")) skillsTop);
  categoryFiles =
    cat:
    let
      kids = builtins.readDir (skillsDir + "/${cat}");
    in
    lib.map (
      skill: lib.nameValuePair ".pi/agent/skills/${cat}/${skill}" { source = skillsDir + "/${cat}/${skill}"; }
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
