---
name: install-plugin
description: "Use when installing a hermes plugin in nix-config."
---

# install-plugin

> **Stub** — salvaged the still-true install pitfalls from the old hermes
> skill set (Dec 2026). Full procedure to be fleshed out later; the core
> plugin mechanics live in skill `hermes-config` (the extraPlugins /
> plugins.enabled / extraPackages triad). Verify anything under TODO against
> the current nix-hermes module before relying on it.

## Pitfalls (verified current)

- **Never `hermes plugins install <x>`** — it pips into the immutable store
  venv and is lost on every rebuild. Plugins are declarative only: build a
  derivation and list it in `extraPlugins` (see `hermes-config`).
- **fetchFromGitHub hashes** — set `hash = ""`, run the build, copy the SRI
  hash from the error message. Don't trust `nix-prefetch-url` output pasted
  in a transcript (it gets truncated / wrong length).
- **A plugin's API-key secret** — ragenix: add `secrets/<name>.age`
  (recipients per `secrets/secrets.nix`), declare it under `age.secrets` in
  `hosts/king/secrets/default.nix`, then add `/run/agenix/<name>` to the
  hermes `environmentFiles`. Never put the key in `settings`.
- **A plugin that shells out to a binary** — the binary must be in
  `services.hermes-agent.extraPackages`; the gateway's curated PATH won't see
  `environment.systemPackages` / `home.packages` (detail in `hermes-config`).

## TODO — flesh out later (verify against current nix-hermes first)

- [ ] Category-selected plugins (`memory.provider` etc. resolve by directory
      name; a `nix-managed-<name>` symlink breaks that lookup) — the old
      skill's "Pattern A′" activation-symlink approach; confirm it still applies.
- [ ] pip-based plugins (`extraPythonPackages`, sealed-venv collision check,
      `buildPythonApplication` + `dontCheckRuntimeDeps`) — the old "Pattern B";
      not used in the current setup, confirm applicability before documenting.
- [ ] ai-memory is a system service + lifecycle hooks (`ai-memory.nix`), NOT
      a venv plugin — cross-reference when fleshing out. (The old skill's
      ai-memory section is stale: it predates `ai-memory.nix` and the parked
      MCP server.)