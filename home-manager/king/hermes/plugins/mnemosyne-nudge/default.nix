{ pkgs, ... }:
{
  # Registered name (plugin.yaml).
  name = "mnemosyne-nudge";
  # Local plugin: the source tree is this directory.
  src = ./.;
  # Periodic save-reminder (every memory.nudge_interval turns) as a
  # pre_llm_call injection — the built-in background review only fires with
  # the built-in store, which is off here.
  plugin = pkgs.runCommand "mnemosyne-nudge" { } ''
    mkdir -p $out
    cp -r ${./.}/. $out/
  '';
}
