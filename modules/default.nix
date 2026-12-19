# Central registry for the self-maintained modules in this directory.
# Each key -> the subdirectory's default.nix, exposed as `modules` via
# specialArgs; reference it as modules.<name>. See `modules/README.md`.
{
  anki-mcp-server = import ./anki-mcp-server;
  arxiv-mcp-server = import ./arxiv-mcp-server;
  conf-to-nix = import ./conf-to-nix;
  goose-cli = import ./goose-cli;
  goose-desktop = import ./goose-desktop;
  helix-trainer = import ./helix-trainer;
  kitsune-mcp = import ./kitsune-mcp;
  mcp-nixos = import ./mcp-nixos;
  opnsense-mcp-server = import ./opnsense-mcp-server;
  rtk = import ./rtk;
}
