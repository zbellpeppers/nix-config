# Remove nix-cachyos-kernel flake input — design

Date: 2026-12-07 · Status: pending approval

## Intent and why

The CachyOS kernel flake input is dead weight: king's kernel already moved
to `linuxPackages_latest` (`hosts/king/boot/default.nix`). The operator is
moving toward mainline/mainstream choices and wants the input gone for
good, not parked for a possible return.

## Goals / non-goals / anti-goals

- **Goal:** no reference to `nix-cachyos-kernel` anywhere in the flake
  (input, lock, overlay wiring, docs).
- **Non-goal:** changing the kernel or kernel-adjacent config — the running
  kernel (`linuxPackages_latest`) is untouched by this change.
- **Non-goal:** touching `proton-cachyos-bin` (`hosts/king/gaming/`) — a
  Proton build, unrelated to the kernel flake despite the name.
- **Anti-goal:** leaving a commented-out input or a "how to re-add" note —
  permanence is the point.

## Constraints

- `flake.lock` regenerates only via a nix command that reads the manifest;
  removing the input from `flake.nix` and running any eval/update drops the
  two lock entries automatically.
- `hosts/default.nix` passes the pinned overlay into every host's package
  set; removing the input without removing the overlay breaks eval.
- Two doc references cite cachyos as rationale (`flake.nix` nix-index-database
  comment; `INDEX.md` lines 10 and 27) — they must be reworded, not just
  deleted, or they dangle.

## Approaches

Chosen: **full strip in one change** — input, overlay wiring, lock entries,
and all doc references together. Rejected: parked/commented input (invites
re-litigating a settled decision), and split code/docs commits (INDEX.md
would be wrong between the two).

## The change

1. `flake.nix` — delete the `nix-cachyos-kernel` input and its comment
   block; reword the `nix-index-database` comment so its
   "same reasoning as nix-cachyos-kernel" clause stands on its own
   (upstream pin matches their CI binary cache).
2. `hosts/default.nix` — delete the `inputs.nix-cachyos-kernel.overlays.pinned`
   entry and its comment.
3. Regenerate `flake.lock` (drops both cachyos entries) via a nix eval pass.
4. `INDEX.md` — line 10: drop `nix-cachyos-kernel` from the input list;
   line 27: "kernel choice (cachyos variants)" → "kernel choice
   (linuxPackages_latest)".
5. `home-manager/king/pi/skills/nix/nix-config/SKILL.md` — remove/adjust
   the cachyos mention.

## Verification

- `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath`
  in the repo (~9 s) — catches manifest/overlay/lock breakage.
- `agent-nix-rebuild dry-build` — inert build of the new closure.
- Human activates later via `./rebuild.sh`; kernel change (if any) lands at
  boot, but this change alters no kernel selection.

## Left to the builder

Exact wording of the reworked comments; whether the lock diff touches
anything besides the two cachyos entries (verify, don't assume — if the
regen moves unrelated pins, stop and report rather than commit churn).