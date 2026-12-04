# Migrate the hermes-agent nix package to a lean wrapper

Recipe for swapping the upstream `NousResearch/hermes-agent` nix package in
`nix-config` for a lean wrapper flake — currently `nix-hermes`
(`github:0xrsydn/nix-hermes-agent`). The wrapper is upstream's own NixOS module
with its own package as the default `services.hermes-agent.package`; it stamps a
real version (upstream reports `0.0.0`, which makes `requires_hermes` plugins
refuse to load) and carries applied patches.

## Why

Upstream's Nix package defaults to version `0.0.0`; plugins gated on
`requires_hermes` refuse to load at that version. The wrapper fixes this by
stamping the release from its `release.nix`, applies carried patches to the
installed Python code, and installs only the optional dependency groups you list
instead of upstream's full set.

## Procedure

1. Add the wrapper as a flake input in `flake.nix` — keep the upstream
   `hermes-agent` input (the wrapper ships no homeManagerModule):
   `nix-hermes.url = "github:0xrsydn/nix-hermes-agent";`
2. Pin it: `nix flake lock --update-input nix-hermes`.
3. Point the NixOS module at the wrapper in `hosts/default.nix`:
   `inputs.hermes-agent.nixosModules.default` → `inputs.nix-hermes.nixosModules.default`.
4. In `home-manager/king/hermes/default.nix`, use the wrapper's package and drop
   any manual version override:
   `package = inputs.nix-hermes.packages."x86_64-linux".default;`
5. Validate rootlessly with `agent-nix-rebuild build` (pre-authorized; the
   sandbox can't escalate, so dry-activate is unavailable — activate from the
   user's own shell).

## Verify the swap

- Resolve the effective version from config, not by running the binary:
  `nix eval --raw '.#nixosConfigurations.<host>.config.services.hermes-agent.package.version'`.
  The `hermes` binary lives in the home-manager user environment, not the system
  toplevel `bin/`, so `$TP/bin/hermes --version` reports "No such file".
- Confirm it matches the wrapper's `release.nix` pin, not necessarily your
  `hermes-agent` input pin — the two can differ by a minor version.

## Pitfalls

- **Wrapper is nixosModules-only.** There is no `homeManagerModules`; keep
  `inputs.hermes-agent` for the home-manager module or the user config breaks.
- **Version follows the wrapper's internal pin.** The package drops to the
  wrapper's version (e.g. 0.23.3), independent of your `hermes-agent` input pin
  (e.g. 0.23.5). Minor mismatch is fine.
- **Lean by default.** The package starts from upstream's `minimal` variant and
  installs only the `messaging` dependency group unless you pass
  `dependencyGroups`. This silently drops optional integrations (TTS/STT, exa,
  modal, daytona, messaging backends). Add the groups you use — e.g.
  `package = inputs.nix-hermes.lib.mkHermesAgent { inherit pkgs; dependencyGroups = ["speech-to-text" "premium-tts"]; }` — the result keeps `.override`, so upstream's `extraDependencyGroups`/`extraPythonPackages` still apply.
