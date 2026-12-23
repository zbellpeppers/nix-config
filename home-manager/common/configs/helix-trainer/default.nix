{
  # helix-trainer opt-in: train against the live Helix keymap instead of
  # the stock one. At startup the trainer reads
  # $XDG_CONFIG_HOME/helix/config.toml (the HM-rendered programs.helix
  # config) — no build-time embedding, so keymap edits take effect on
  # the next launch. Gameplay only; menus keep the stock keymap.
  # Store symlink: the app only writes this file back if its own
  # settings UI was modified, and that write then fails against the
  # store — this file is managed here, not in the app.
  xdg.configFile."helix-trainer/config.json".text = builtins.toJSON {
    config.use_helix_keymap = true;
  };
}
