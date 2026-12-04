---
name: xonsh-xontribs
description: "Use when editing modules/xonsh-xontribs.nix in nix-config."
---

# xonsh-xontribs

## When to Use

Before changing what gets installed into xonsh's Python environment
(xontribs + extra Python packages) in nix-config.

## What it is

`modules/xonsh-xontribs.nix` is the single source of truth for xonsh's
Python environment. Its one consumer is the NixOS `programs.xonsh`
config (`system/programs/default.nix` → `extraPackages`) — the shell
launched interactively (queen's login shell plus the emergency fallback
since the 2026-12 shed migration). The prewarmed foot wrapper that once
consumed it alongside was removed together with the `xonsh-prewarmed`
module (2026-12).

## The `ps:` trick

The xonsh package's `extraPackages` is a **function over the Python packages
set** (see nixpkgs `pkgs/by-name/xo/xonsh/package.nix`); a plain list is
coerced to one. So this file returns a `ps: [...]` function, which the call
site uses directly.

## Pitfalls

- Don't "simplify" the `ps:` function into a plain list — the xonsh package
  expects a function over the packages set, and the derivation must move
  together with nixpkgs updates.