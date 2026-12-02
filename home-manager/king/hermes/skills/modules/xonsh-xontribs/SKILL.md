---
name: xonsh-xontribs
description: "Use when editing modules/xonsh-xontribs.nix in nix-config."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [nix, xonsh, nix-config]
    related_skills: [nix-config, xonsh-prewarmed]
---

# xonsh-xontribs

## When to Use

Before changing what gets installed into xonsh's Python environment
(xontribs + extra Python packages) in nix-config.

## What it is

`modules/xonsh-xontribs.nix` is the single source of truth for xonsh's
Python environment. It is consumed in **two places that must stay in
lockstep**:

- the NixOS `programs.xonsh` config (`system/programs/default.nix`) → the
  shell you launch interactively, and
- the prewarmed foot wrapper
  (`home-manager/common/configs/foot/default.nix`) → the millisecond
  prewarmed shell.

Changing one consumer without the other desyncs the two shells — the
prewarmed shell would boot with different xontribs than the interactive
one.

## The `ps:` trick

The xonsh package's `extraPackages` is a **function over the Python packages
set** (see nixpkgs `pkgs/by-name/xo/xonsh/package.nix`); a plain list is
coerced to one. So this file returns a `ps: [...]` function, which satisfies
both call sites directly.

## Pitfalls

- Don't "simplify" the `ps:` function into a plain list at a call site —
  both consumers rely on it being the same derivation so they move together
  across nixpkgs updates.
