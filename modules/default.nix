# Central registry for the self-maintained modules in this directory.
# Each key -> the subdirectory's default.nix, exposed as `modules` via
# specialArgs; reference it as modules.<name>. See skill `modules-registry`.
{
  conf-to-nix = import ./conf-to-nix;
  drm-colortemp = import ./drm-colortemp;
  helix-trainer = import ./helix-trainer;
  opnsense-mcp-server = import ./opnsense-mcp-server;
  pi-coding-agent = import ./pi-coding-agent;
  pi-subagents = import ./pi-subagents;
  rtk = import ./rtk;
  tokenjuice = import ./tokenjuice;
}
