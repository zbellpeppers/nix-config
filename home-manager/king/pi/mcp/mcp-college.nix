# Project exposure overrides for pi sessions launched in ~/College —
# rendered to ~/College/.pi/mcp.json by mcp/default.nix. Entries override
# enabled/exposure/toolExposure only; command/env are inherited from the
# same-named user-level server.
{
  # College's working loop (AGENTS.md): notes → trilium, papers → arxiv.
  # anki stays deferred — 53 tools; auto-recall activates on relevance.
  "trilium" = {
    exposure = "direct";
  };
  # arxiv: only the reading loop direct (~0.9k tok/turn); watch/alert/
  # latex machinery stays deferred — auto-recall covers check_alerts.
  "arxiv" = {
    toolExposure = {
      search_papers = "direct";
      semantic_search = "direct";
      get_abstract = "direct";
      read_paper = "direct";
      read_paper_section = "direct";
      download_paper = "direct";
      list_papers = "direct";
      export_citations = "direct";
      # project toolExposure REPLACES the global one (shallow merge) — carry
      # the user-level codemode pin here too or reindex falls back to deferred
      reindex = "codemode";
    };
  };
}
