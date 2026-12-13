---
name: openclaw-config
description: "Use when configuring, operating, or debugging the openclaw agent gateway on king (home-manager/king/openclaw/, nix-openclaw flake input): service won't start, config/token changes, updating the input, workspace or SOUL.md files. Trigger signals: 'openclaw', 'openclaw gateway', 'nix-openclaw', 'programs.openclaw', 'openclaw not starting', 'update openclaw', 'gateway port 18789', 'OPENCLAW_NIX_MODE', 'openclaw token'."
---

# openclaw (king)

Self-hosted agent gateway on radiance/qwen, revived 2026-12-09 from the
Dec 8 trial. User decisions: radiance backend, nix-config module
placement, **local mode — no channels; WebUI via OPNsense vhost `openclaw.bpf.onl`**.

## Layout

- Module: `home-manager/king/openclaw/default.nix` imports
  `inputs.nix-openclaw.homeManagerModules.openclaw` → `programs.openclaw.*`.
- Flake input `nix-openclaw` = `github:openclaw/nix-openclaw/v2026.12.8`
  (official org repo; pinned to a release tag — bump the tag in the URL and
  refresh with `nix flake lock --update-input nix-openclaw`). NOT nixpkgs'
  binary-only `openclaw` package (no module,
  flagged `knownVulnerabilities`), and not the third-party
  `Scout-DJ/openclaw-nix` hardened-module flake.
- Overlay in `hosts/default.nix` provides `pkgs.openclaw` (CLI/TUI + gateway).
- Runtime: `openclaw-gateway` systemd **user** service, 0.0.0.0:18789 —
  LAN-visible, token auth via agenix `openclaw_gateway_token` (env
  `OPENCLAW_GATEWAY_TOKEN`) is the only gate; reverse-proxied by OPNsense as
  `openclaw.bpf.onl`. Model: `vllm/qwen` via
  `models.providers.vllm` (radiance vLLM at 127.0.0.1:8000). The provider id
  must be `vllm`: the qwen chat-template thinking ladder is wired into the
  bundled vllm provider extension; a custom id gets binary thinking at best.
- Workspace bootstrap: `home-manager/king/openclaw/workspace/` (AGENTS,
  TOOLS, IDENTITY, USER); SOUL.md is pi's soul file
  (`home-manager/king/pi/extensions/soul/soul.md`) copied verbatim — keep
  the two in sync when either changes.
- Skills: `home-manager/king/openclaw/skills/` is copied into one store
  bundle and loaded via `skills.load.extraDirs` — the LOWEST precedence tier
  (workspace > project `.agents/skills` > `~/.agents/skills` > managed >
  workshop > bundled shadow same names). Adding a skill = adding a directory;
  no Nix edit needed (the bundle is a plain `cp -r`).

## Operating rules

- `OPENCLAW_NIX_MODE=1` is set by the module (`instance.nix`): config is
  nix-managed — changes are repo edits + rebuild, never CLI-side writes.
- **`programs.openclaw.environment` entries are exported inside the gateway
  wrapper script**, not in the unit's `Environment=` — values that look like
  file paths are read at runtime unless the var name ends in `_FILE`. Verify
  env via the wrapper/option eval, not `systemctl show`.
- Option shapes: the config schema is generated upstream
  (`nix/generated/openclaw-config-options.nix` in the flake input, ~300 KB);
  hand-written module options live in
  `nix/modules/home-manager/openclaw/`. Grep those; docs.openclaw.ai returns
  only site nav — read the docs bundled with the gateway package instead
  (`<openclaw-gateway store path>/lib/node_modules/openclaw/docs`; find it
  with `fd -H 'openclaw-gateway' /nix/store`).
- Verify without activating: eval the rendered unit —
  `nix eval --raw .#nixosConfigurations.king.config.home-manager.users.zachary.systemd.user.services.openclaw-gateway.Service.ExecStart`
  (or `.Service` as `--json`). Inert validation via nix-agent MCP (skill
  `nix-agent`): eval smoke → `check dry-build`/`dry-activate` → `diff`;
  apply with `switch` (confirm first when Zachary hasn't asked for the
  switch — soul.md); `./rebuild.nu` stays the human entrypoint. After
  activation check `systemctl --user status openclaw-gateway`.
- First build of the gateway package (pnpm/rolldown) takes minutes — run it
  through nix-agent `build` or a background exec, not inline.
- Security: nixpkgs flags openclaw `knownVulnerabilities` (an LLM parses
  untrusted input with full user access; it runs as zachary) — keep the
  workspace scoped.

## Pitfalls

- User half-remembered the repo name ("openclaw-nix or nix-openclaw"):
  GitHub repo search for both orderings surfaced the official
  `openclaw/nix-openclaw` alongside third-party variants — prefer the
  official org repo, and search name variants when the user is fuzzy.
- The upstream HM module file
  `nix/modules/home-manager/openclaw/openclaw.nix` is a 1-line re-export;
  the real options are in the `openclaw/` subdir (options.nix, config.nix,
  instance.nix, …).
- `gateway.bind` is a generated **enum** (`auto|lan|loopback|custom|tailnet`),
  not a raw address — `bind = "0.0.0.0"` fails eval with an assertion buried
  in nixpkgs. Exact address = `bind = "custom"` + sibling
  `customBindHost = "0.0.0.0"` (both in the generated schema,
  `nix/generated/openclaw-config-options.nix` — grep `customBindHost`).
  Verify after switch: `ss -tln` + the rendered `~/.openclaw/openclaw.json`.
- Behind a reverse proxy (OPNsense `openclaw.bpf.onl` → :18789): every proxied
  request otherwise dies with `proxy_attribution_required`. Fix: set
  `gateway.trustedProxies = [ "192.168.5.1" ]` (the proxy IP, narrowly) — the
  router's nginx appends `$proxy_add_x_forwarded_for`, so the gateway reads the
  real client from the rightmost entry. Also needs king's firewall to allow
  18789 from the LAN (`hosts/king/network/default.nix` extraInputRules).