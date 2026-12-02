# Skills and skins — the files hermes reads at startup, deployed to
# $HERMES_HOME as store symlinks (read-only: edit the repo copy, never the
# live link). Also owns the skills-wipe activation.
#
# This module is the SOLE owner of home.file in the hermes section, so the
# keys below must not overlap with anything else (they don't: .hermes/skills/*
# and .hermes/skins/* are hermes' alone).
{ lib, pkgs, ... }:
let
  skillsDir = ./.;
  skinsDir = ../skins;

  # Two levels under ./skills/: a top-level dir with its own SKILL.md is a
  # skill; one without is a category (children link as <category>/<name>,
  # plus DESCRIPTION.md when present). Category dirs are real dirs, so
  # hub-installed skills coexist with the store symlinks.
  skillsTop = lib.attrNames (
    lib.filterAttrs (name: entryType: entryType == "directory") (builtins.readDir skillsDir)
  );
  isSkillDir = dir: (builtins.readDir dir) ? "SKILL.md";
  flatSkillFiles = lib.map (
    name: lib.nameValuePair ".hermes/skills/${name}" { source = skillsDir + "/${name}"; }
  ) (lib.filter (name: isSkillDir (skillsDir + "/${name}")) skillsTop);
  categoryFiles =
    cat:
    let
      kids = builtins.readDir (skillsDir + "/${cat}");
    in
    (lib.map (
      skill: lib.nameValuePair ".hermes/skills/${cat}/${skill}" { source = skillsDir + "/${cat}/${skill}"; }
    ) (lib.attrNames (lib.filterAttrs (name: entryType: entryType == "directory") kids)))
    ++ lib.optional (kids ? "DESCRIPTION.md") (
      lib.nameValuePair ".hermes/skills/${cat}/DESCRIPTION.md" {
        source = skillsDir + "/${cat}/DESCRIPTION.md";
      }
    );
  skillFiles =
    flatSkillFiles
    ++ lib.flatten (
      lib.map categoryFiles (lib.filter (name: !isSkillDir (skillsDir + "/${name}")) skillsTop)
    );

  # Skins: every .yaml in ../skins, linked as .hermes/skins/<name>.
  skinFiles = lib.mapAttrs'
    (name: _: lib.nameValuePair ".hermes/skins/${name}" { source = skinsDir + "/${name}"; })
    (
      lib.filterAttrs (name: entryType: entryType == "regular" && lib.hasSuffix ".yaml" name) (
        builtins.readDir skinsDir
      )
    );

  # The plugin registry, for the lcm-x bundled skill (keeps the plugin
  # declared exactly once).
  pluginDefs = import ../plugins { inherit lib pkgs; };
in
{
  home.file =
    (lib.listToAttrs skillFiles)
    // skinFiles
    // {
      # Bundled hermes-lcm skill from the LCM-X plugin.
      ".hermes/skills/hermes-lcm" = {
        source = "${pluginDefs."lcm-x".src}/skills/hermes-lcm";
      };
    };

  # Wipe unmanaged skills on every switch, skills are declared or die.
  home.activation.skillsWipe = ''
    ${pkgs.writeShellScript "skills-wipe" ''
      exec ${pkgs.xonsh}/bin/xonsh ${
        pkgs.writeTextFile {
          name = "skills-wipe.xsh";
          destination = "/skills-wipe.xsh";
          text = builtins.readFile ../skills-wipe.xsh;
        }
      }/skills-wipe.xsh "$@"
    ''}
  '';
}
