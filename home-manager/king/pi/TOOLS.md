# Tools

pi's tool catalog. **DEFERRED** tools cost zero tokens until loaded — call
`tool_search` with a plain-language capability description to activate one; it
stays loaded for the rest of the session. auto-recall also surfaces relevant
deferred tools per message. This file is the map; `tool_search` is the loader.

## Direct (always in context)

- `read` / `bash` / `edit` / `write` — file and shell operations
- `ask_user_question` — structured multiple-choice questions to the user
- `tool_search` — load deferred/codemode tools by meaning (the loader)
- `codemode` — run JS scripts over deferred MCP namespaces
- `vcc_recall` — recall this session's compacted history
- `bg_run` / `bg_status` / `bg_logs` / `bg_kill` — durable background shell jobs
- `list_mcp_resources` / `list_mcp_resource_templates` / `read_mcp_resource` — MCP resources

## Deferred — call `tool_search` to load

### memory (ai-memory wiki)
- `memory_query` — fused search over the project memory wiki
- `memory_read_page` — full body of one wiki page
- `memory_recent` — recently updated wiki pages
- `memory_write_page` — create/update a durable wiki page
- `memory_read_session_observations` — session transcript observations

### nix-agent (NixOS rebuild ops)
- `eval_config` / `diff` / `switch` / `check` / `build` / `generations` / `rollback` / `locate_option`

### github
- `search_issues` / `issue_read` / `search_pull_requests` / `pull_request_read` / `search_repositories`

### searxng (web)
- `searxng_web_search` — metasearch the web
- `web_url_read` — fetch a URL as readable markdown

### nixpkgs / NixOS data
- `mcp__mcp_nixos__nix` — query packages, NixOS options, flakes, store

### episodic (large servers — discover via `tool_search`)
- `context7` — up-to-date library/framework docs
- `opnsense` — router REST API (81 tools; read-only)
- `arxiv` — literature search + downloads
- `anki` — flashcards (53 tools; needs Anki running)
- `trilium` — notes search/read/create (needs Trilium running)
- `kitsune` — drive the open Firefox-based browser

## Codemode — reach from `codemode` scripts only

- searxng: `searxng_search_suggestions`, `searxng_instance_info`, `reverse_image_search`
- the remainder of each server's surface above
