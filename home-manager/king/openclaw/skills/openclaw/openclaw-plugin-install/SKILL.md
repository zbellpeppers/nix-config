---
name: openclaw-plugin-install
description: "Installing or adding an OpenClaw catalog plugin on king: CLI install is refused by Nix-managed config; yields a declarative repo edit with verified build."
---

# Install an OpenClaw catalog plugin (king)

1. Find the package: `plugins` tool `{action:"search", source:"official", query:"<term>"}`; note the package name and runtime id (e.g. `@openclaw/diffs` → `diffs`).
2. Confirm the id is supported by the pinned nix-openclaw input: locate the input source with `nix eval --impure --raw --expr '(builtins.getFlake "/home/zachary/nix-config").inputs.nix-openclaw.outPath'`, then read `nix/generated/openclaw-runtime-plugins/report.json` and check `.supported[].id`. Ids not in the list go through `programs.openclaw.runtimePluginSources` with an exact `npm:` spec and nix hash instead. Never retry via `openclaw plugins install` — this gateway's config is Nix-managed and the CLI refuses writes (OPENCLAW_NIX_MODE_CONFIG_IMMUTABLE).
3. Edit `home-manager/king/openclaw/plugins/default.nix` (it receives `{ aiMemoryOpenclawPlugin, pkgs }` from `../default.nix`): add the id to `plugins.allow`, add `"${pkgs.openclawRuntimePlugins.<id>}"` to `plugins.load.paths`, and set `plugins.entries.<id>.enabled = true`.
4. Use the dashed id as the package-set attribute name (e.g. `pkgs.openclawRuntimePlugins."diffs-language-pack"`); the camelCase `attrName` in the generated per-plugin `.nix` is metadata only and fails eval with a missing attribute.
5. Keep using raw `plugins.load.paths` rather than switching to the `programs.openclaw.runtimePlugins` option while other load paths exist — the module asserts the two cannot be mixed.
6. Verify: `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` (catches attribute and assertion errors in seconds), then `nix build --no-link` the plugin paths to prove they build. Commit and push.
7. Plugins load only on activation; ask Zachary before switching (he has not requested the switch by asking for the install).
