---
name: web-search
description: "Use when searching the web or reading a page."
author: "Zachary Bell Peppers"
version: "2"
metadata:
  hermes:
    tags: [web, search, research]
    related_skills: [grounded-citations]
---

# web-search

Web search and page reading run through the **mcp-searxng** MCP server (self-hosted
SearXNG). The built-in `web_search`/`web_extract` tools are disabled
(`agent.disabled_toolsets: [web]`) — do not look for them. Use the mcp-searxng tools
below. They are deferred: find them with `tool_search`, load exact params with
`tool_describe`, then invoke with `tool_call`.

## Search — `mcp__mcp_searxng__searxng_web_search`

- Takes a search `query`; returns titles, URLs and snippets from the SearXNG instance.
- Queries may include backend-supported operators: `site:domain`, `filetype:pdf`,
  `intitle:word`, `-term`, `"exact phrase"`.
- Prefer 2–3 angled searches over one broad one; tighten with an operator rather than
  adding keywords.

## Read a page — `mcp__mcp_searxng__web_url_read`

- Takes a known `url`; returns the page as text/Markdown (HTML, structured text, bounded
  PDF). This is the page-extraction path — there is no `web_extract`.
- For long pages, target the headings/sections you need rather than the whole body.

## Rules

- Never send authentication cookies or session tokens to external URLs.
- If a page returns a login wall, CAPTCHA or block page, report the URL and stop; do not
  attempt to bypass it.
