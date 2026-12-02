# Central registry for the self-maintained modules in this directory.
# Each key -> the subdirectory's default.nix, exposed as `modules` via
# specialArgs; reference it as modules.<name>. See skill `modules-registry`.
{
  conf-to-nix = import ./conf-to-nix;
  drm-colortemp = import ./drm-colortemp;
  exiled-exchange = import ./exiled-exchange;
  scalpel = import ./scalpel;
  xonsh-prewarmed = import ./xonsh-prewarmed;
 }
