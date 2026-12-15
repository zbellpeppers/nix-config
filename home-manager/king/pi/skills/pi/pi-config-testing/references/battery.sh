#!/usr/bin/env bash
# pi-config-testing battery: fresh headless pi process per prompt against the
# switched-in config; report auto-recall injection shape from each transcript.
# Usage: battery.sh [prompt-class ...]  (default: all). Assert by eye/script
# on the printed sections= names= lines; see SKILL.md Pitfalls.
set -u
SCRATCH=${SCRATCH:-/tmp/agents/pi-config-testing}
CASES=(
  "nix-verify|verify the nixos config change builds and apply it"
  "nu-script|write a nushell script to batch-rename these screenshots"
  "web-search|search the web for nixos 26.05 release notes"
  "trivial|ok"
  "rebuild-rb|rebuild and roll back the last generation"
)
for case in "${CASES[@]}"; do
  name="${case%%|*}"; prompt="${case#*|}"
  rm -rf "$SCRATCH/sessions-$name"; mkdir -p "$SCRATCH/sessions-$name"
  # cwd = project whose project-scope skills must load
  (cd "${PICT_CWD:-$HOME/nix-config}" && PI_AR_TIMEOUT_MS=15000 timeout 25 \
    pi -p --session-dir "$SCRATCH/sessions-$name" --thinking off "$prompt" \
    >"$SCRATCH/$name.out" 2>&1)
  J=$(find "$SCRATCH/sessions-$name" -name '*.jsonl' | head -1)
  [ -z "$J" ] && { echo "$name: NO SESSION FILE"; continue; }
  python3 - "$name" "$J" <<'EOF'
import json, re, sys
name, path = sys.argv[1], sys.argv[2]
inj = None
for line in open(path):
    if '"auto-recall"' not in line: continue
    m = json.loads(line)
    if m.get("customType") == "auto-recall": inj = m.get("content", ""); break
if inj is None:
    print(f"{name}: NO-INJECTION"); sys.exit(0)
sections = re.findall(r"^(memory|relevant tools|relevant skills)", inj, re.M)
names = re.findall(r"- (mcp__\S+|\S+) \(\d\.\d\d\)", inj)
print(f"{name}: sections={sections} names={names}")
EOF
done
