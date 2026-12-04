# Central registry for the self-maintained modules in this directory.
# Each key -> the subdirectory's default.nix, exposed as `modules` via
# specialArgs; reference it as modules.<name>. See skill `modules-registry`.
{
  conf-to-nix = import ./conf-to-nix;
  drm-colortemp = import ./drm-colortemp;
  exiled-exchange = import ./exiled-exchange;
  pi-coding-agent = import ./pi-coding-agent;
  scalpel = import ./scalpel;
  tokenjuice = import ./tokenjuice;
  xonsh-prewarmed = import ./xonsh-prewarmed;
 }
