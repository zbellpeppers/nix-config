#!/usr/bin/env xonsh
# skills-wipe.xsh — remove unmanaged skills from ~/.hermes/skills.
#
# Nix-managed skills are store symlinks (home-manager deploys them; we never
# descend into them); bundled skills are real dirs whose declared name:
# appears in .bundled_manifest. Anything else is agent-created (skill_manage)
# and gets removed here so the nix-config repo stays the only durable skill
# source. Runs on every switch via home.activation.skillsWipe.
#
# Pure Python on purpose: home.activation runs with a minimal PATH, and the
# old shell version's grep/find dependencies were its failure mode.
import os
import shutil
import sys

skills_dir = os.path.join(os.path.expanduser("~"), ".hermes", "skills")
manifest = os.path.join(skills_dir, ".bundled_manifest")

if not os.path.isdir(skills_dir) or not os.access(manifest, os.R_OK):
    sys.exit(0)

with open(manifest) as f:
    bundled = {line.split(":", 1)[0].strip() for line in f if line.strip()}

def skill_dirs():
    # Top-level skill dirs, plus one level below category dirs. Nix-managed
    # entries are store symlinks and are skipped.
    for entry in os.scandir(skills_dir):
        if entry.is_symlink() or not entry.is_dir(follow_symlinks=False):
            continue
        yield entry.path
        for sub in os.scandir(entry.path):
            if sub.is_dir(follow_symlinks=False):
                yield sub.path

for dir in skill_dirs():
    skill_md = os.path.join(dir, "SKILL.md")
    if not os.path.isfile(skill_md):
        continue
    name = ""
    with open(skill_md) as f:
        for line in f:
            if line.startswith("name:"):
                name = line.split(":", 1)[1].strip()
                break
    if not name:
        continue
    if not os.access(skill_md, os.W_OK):
        continue  # read-only => bundled/package => keep
    if name in bundled:
        continue
    print(f"skills-wipe: removing unmanaged skill '{name}' ({dir})")
    try:
        shutil.rmtree(dir)
    except OSError as e:
        print(f"skills-wipe: FAILED to remove '{name}' ({dir}): {e}")
