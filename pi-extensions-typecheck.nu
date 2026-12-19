#!/usr/bin/env nu
# Typecheck the in-repo pi extensions with tsc --strict against the
# installed pi-coding-agent's own .d.ts. The nix build does not typecheck
# extensions (jiti strips types at load), so run this before ./rebuild.nu
# after editing home-manager/king/pi/extensions/*.
#
# Usage: ./pi-extensions-typecheck.nu
# Exit code is tsc's: 0 = clean, non-zero = type errors.

let repo = $env.PWD
let ext_src = $repo | path join "home-manager" "king" "pi" "extensions"
let scratch = "/tmp/agents/pi-typecheck"

# The pi-monorepo root IS the @earendil-works/pi-coding-agent package
# (dist/index.d.ts, package.json name); resolve it through the pi binary.
let pi_bin = (^readlink -f ((which pi).path.0))

let monorepo = (
    $pi_bin
    | path dirname
    | path dirname
    | path join "lib" "node_modules" "pi-monorepo"
)

if not ($monorepo | path exists) {
    error make {msg: $"pi-monorepo not found at ($monorepo) — is pi installed?"}
}

mkdir $scratch
rm -rf ($scratch | path join "ext")
^cp -r $ext_src ($scratch | path join "ext")
# Mirror the extensions/default.nix bundles: embed.ts sits beside
# each consumer's index.ts in the store copy, so replicate that here.
for name in ["tool-search" "skill-search" "auto-recall"] {
    ^cp ($scratch | path join "ext" "shared" "embed.ts") ($scratch | path join "ext" $name "embed.ts")
}
mkdir ($scratch | path join "node_modules" "@earendil-works")
^ln -sfn $monorepo ($scratch | path join "node_modules" "@earendil-works" "pi-coding-agent")
^ln -sfn ($monorepo | path join "node_modules" "typebox") ($scratch | path join "node_modules" "typebox")

let files = (
    (glob ($scratch | path join "ext" "*" "index.ts")) ++
    (glob ($scratch | path join "ext" "*" "embed.ts")) ++
    (glob ($scratch | path join "ext" "rtk" "rtk.ts")) ++
    (glob ($scratch | path join "ext" "**" "*.test.ts"))
)

^nix shell nixpkgs#typescript --command tsc --noEmit --skipLibCheck --allowImportingTsExtensions --module esnext --moduleResolution bundler --target es2022 --strict --types node --typeRoots ($monorepo | path join "node_modules" "@types") ...$files
