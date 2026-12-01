---
name: web-search
description: "Use when searching the web or reading a page."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [web, search, research]
    related_skills: [grounded-citations]
---

# web-search

## When to Use

Any task that needs current information, facts not in training data, or content from a specific URL.

## Search

Primary — the `web_search` tool:

- Takes `query` and an optional `limit` (default 5, max 100). Returns titles, URLs and snippets.
- Queries may include backend-supported operators: `site:domain`, `filetype:pdf`, `intitle:word`, `-term`, `"exact phrase"`.
- Prefer 2–3 angled searches over one broad one, and tighten with an operator rather than adding keywords.

## Extract page content

Primary — `web_extract`:

- Takes a list of up to 5 URLs and an optional `char_limit`. Returns clean markdown per page.
- Pages above the budget are head+tail truncated, with a footer pointing at the full text saved on disk — page through it with `read_file` (or `web_extract` with a raised `char_limit`) when you need the middle.
- Inline images appear as `[IMAGE: alt]` placeholders; pass `char_limit` you can actually use, not a huge one.

Fallback when the extract backend is SearXNG — SearXNG is search-only, so `web_extract` fails with "SearXNG is a search-only backend and cannot extract URL content". Use mcp-fetch instead (it returns markdown):

- Tool: `mcp__mcp_server_fetch__fetch` (deferred — `tool_describe` then `tool_call`). Required `url`; optional `max_length` (default 5000), `start_index` to resume a truncated page, `raw: true` for unsimplified HTML, `timeout_ms` for a slow server.

## Rules

- Never send authentication cookies or session tokens to external URLs.
- If a page returns a login wall, CAPTCHA or block page, report the URL and stop; do not attempt to bypass it.
