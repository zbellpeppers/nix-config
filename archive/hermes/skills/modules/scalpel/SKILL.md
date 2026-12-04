---
name: scalpel
description: "Use when maintaining scalpel in nix-config."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [nix, nix-config, appimage]
    related_skills: [nix-config]
---

# scalpel

## When to Use

Maintaining `modules/scalpel/default.nix` (AppImage wrap) in nix-config.

## What it is

scalpel (https://github.com/scalpelpoe/scalpel) — Path of Exile's First
Fourth-Party Tool.

## extraPkgs rationale (verified 2026-11-09)

Verified by disassembling the 1.0.5 AppImage (Electron 32.3.3 / Chromium
128) with readelf NEEDED + ldd.

The main binary links directly against:
glib (glib/gobject/gio), nss (nss3/nssutil3/smime3), nspr, dbus, atk,
at-spi2-atk (atk-bridge), at-spi2-core (atspi), cups, libdrm, gtk3, pango,
cairo, X11/Xcomposite/Xdamage/Xext/Xfixes/Xrandr, gbm (mesa), expat, xcb and
xkbcommon.

The AppImage bundles its own copies of libnotify, libXtst, libXss,
libappindicator, libindicator, libgconf, libEGL, libGLESv2, libffmpeg and
the Vulkan loader, so those do **NOT** need to come from Nix. libuuid,
libxkbfile, libxshmfence and systemd (libudev) are not linked at all.

**Tray icon note:** Electron dlopens the bundled libappindicator for
appindicator-based tray icons; that path would additionally need `pkgs.gtk2`
(libgtk-x11-2.0) and `pkgs.libdbusmenu-gtk3`. They are intentionally omitted
because gtk2 is flagged as broken in current nixpkgs (NixOS 27.05 migration,
nixpkgs#410814); without them the tray falls back to the bundled XEmbed
implementation (libXtst).

If the AppImage's Electron/Chromium version changes, re-verify the linked
list before trusting `extraPkgs`.

## How to update

1. Bump `version`.
2. Run `modules/scalpel/update-hashes.xsh` — fetches the AppImage hash
   (nix-prefetch-url, no build) and writes it back.
3. Watch for: desktop file / icon paths in `extraInstallCommands` and the
   AppImage layout.
