# Pi skills → ~/.pi/agent/skills/ store symlinks (read-only: edit the repo copy).
# Dir with SKILL.md → <name>; dir without → category, children → <category>/<name>.
# Pi discovers recursively. This module solely owns the .pi/agent/skills/* keys.
# (~/.agents/skills, the AgentSkills standard dir, stays free for other agents.)
{
  lib,
  pkgs,
  ...
}: let
  skillsDir = ./.;

  skillsTop = lib.attrNames (
    lib.filterAttrs (name: entryType: entryType == "directory") (builtins.readDir skillsDir)
  );
  isSkillDir = dir: (builtins.readDir dir) ? "SKILL.md";
  flatSkillFiles = lib.map (
    name: lib.nameValuePair ".pi/agent/skills/${name}" {source = skillsDir + "/${name}";}
  ) (lib.filter (name: isSkillDir (skillsDir + "/${name}")) skillsTop);
  categoryFiles = cat: let
    kids = builtins.readDir (skillsDir + "/${cat}");
  in
    lib.map (
      skill: lib.nameValuePair ".pi/agent/skills/${cat}/${skill}" {source = skillsDir + "/${cat}/${skill}";}
    ) (lib.attrNames (lib.filterAttrs (name: entryType: entryType == "directory") kids));
  skillFiles =
    flatSkillFiles
    ++ lib.flatten (
      lib.map categoryFiles (lib.filter (name: !isSkillDir (skillsDir + "/${name}")) skillsTop)
    );

  scopes = import ./scopes.nix;

  # Drift lint: the tree and scopes.nix must match exactly; eval fails with
  # the mismatch list otherwise.
  diskCats = lib.sort lib.lessThan (lib.filter (n: !(isSkillDir (skillsDir + "/${n}"))) skillsTop);
  scopeCats = lib.sort lib.lessThan (lib.attrNames scopes);
  diskSkills = lib.sort lib.lessThan (lib.flatten (lib.map (
      cat:
        lib.map (n: "${cat}/${n}")
        (lib.attrNames (lib.filterAttrs (n: t: t == "directory" && (builtins.readDir (skillsDir + "/${cat}/${n}")) ? "SKILL.md")
            (builtins.readDir (skillsDir + "/${cat}"))))
    )
    diskCats));
  scopeSkills = lib.sort lib.lessThan (lib.flatten (lib.map (cat: lib.map (n: "${cat}/${n}") (lib.attrNames scopes.${cat})) scopeCats));
  flatSkills = lib.sort lib.lessThan (lib.filter (n: isSkillDir (skillsDir + "/${n}")) skillsTop);
  problems =
    (lib.map (x: "on disk, missing from scopes.nix: ${x}") (lib.filter (x: !(lib.elem x scopeSkills)) diskSkills))
    ++ (lib.map (c: "category on disk, missing from scopes.nix: ${c}") (lib.filter (c: !(lib.elem c scopeCats)) diskCats))
    ++ (lib.map (x: "in scopes.nix, missing on disk: ${x}") (lib.filter (x: !(lib.elem x diskSkills)) scopeSkills))
    ++ (lib.map (c: "category in scopes.nix, missing on disk: ${c}") (lib.filter (c: !(lib.elem c diskCats)) scopeCats))
    ++ (lib.map (x: "flat skill not allowed under the category taxonomy: ${x}") flatSkills);

  # Skills INDEX.md (phase-1 static, full catalog, no direct/deferred markers):
  # injected via programs.pi-coding-agent.context (~/.pi/agent/AGENTS.md).
  indexText = lib.concatStringsSep "\n" (lib.flatten (lib.map (
    cat: let
      sk = scopes.${cat};
    in
      ["## ${cat}"]
      ++ lib.map (n: "- ${n} — ${sk.${n}.blurb} (${cat}/${n})") (lib.sort lib.lessThan (lib.attrNames sk))
      ++ [""]
  ) (lib.filter (c: scopes.${c} != {}) scopeCats)));
  contextText =
    "# Skills\n\npi's skill catalog — this file is the map. A skill loads by reading its SKILL.md (paths relative to ~/.pi/agent/skills/); the prompt's skills section carries full descriptions for the direct set. Fuzzy discovery: `skill_search`.\n\n"
    + indexText;
in
  if problems == []
  then {
    home.file = lib.listToAttrs skillFiles;
    programs.pi-coding-agent.context = contextText;
  }
  else throw ("skills tree <-> scopes.nix drift:\n" + lib.concatStringsSep "\n" problems)
