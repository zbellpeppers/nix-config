#!/usr/bin/env shed
# skills-wipe.sh — remove unmanaged skills from ~/.hermes/skills.
#
# Nix-managed skills are store symlinks (home-manager deploys them; find does
# not descend into them); bundled skills are real dirs whose declared name:
# appears in .bundled_manifest. Anything else is agent-created (skill_manage)
# and gets removed here so the nix-config repo stays the only durable skill
# source. Runs on every switch via home.activation.skillsWipe.
#
# Hardening (all three verified against real failures):
#   - grep, not rg: home.activation runs with a minimal PATH where rg is
#     absent; a missing rg made every skill look unmanaged (grep/sed/find
#     are present in that environment).
#   - Writability guard: bundled/package files are read-only, agent-created
#     ones are writable. A read-only skill is kept no matter what the
#     manifest says — the class-level stop for manifest races.
#   - `rm -rf ... || echo FAILED`: under set -e a failing rm (read-only
#     contents) used to kill the loop mid-run, leaving a half-removed skill.
#
# shed 0.49.1 + set -e pitfalls avoided: no `continue` in for loops (kills
# the loop at `done`), no functions returning via `return` (status propagates
# as failure). Hence: find-driven single loop, if/elif with `:` no-ops.
set -eu

d="$HOME/.hermes/skills"
manifest="$d/.bundled_manifest"

if [ ! -d "$d" ]; then exit 0; fi
if [ ! -r "$manifest" ]; then exit 0; fi

# Candidate skill dirs: top-level (SKILL.md at find-depth 2) and one level
# below category dirs (depth 3). find without -L never descends into the
# nix-managed store symlinks.
for f in $(find "$d" -maxdepth 3 -name SKILL.md); do
    dir=${f%/SKILL.md}
    name=$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -1)
    if [ -L "$dir" ] || [ ! -d "$dir" ] || [ -z "$name" ]; then
        :
    elif [ ! -w "$f" ]; then
        :                              # read-only => bundled/package => keep
    else
        if grep -q "^$name:" "$manifest"; then
            :
        else
            echo "skills-wipe: removing unmanaged skill '$name' ($dir)"
            rm -rf "$dir" 2>/dev/null || echo "skills-wipe: FAILED to remove '$name' ($dir)"
        fi
    fi
done
