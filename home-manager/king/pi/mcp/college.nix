# Project exposure overrides for pi sessions launched in ~/College —
# rendered to ~/College/.pi/mcp.json by mcp/default.nix. Entries override
# enabled/exposure/toolExposure only; command/env are inherited from the
# same-named user-level server.
{
  # College's working loop (AGENTS.md): notes → trilium, papers → arxiv.
  # anki stays deferred — 53 tools; auto-recall activates on relevance.
  "trilium" = { exposure = "direct"; };
  "arxiv" = { exposure = "direct"; };
}