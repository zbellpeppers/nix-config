---
name: web-search
description: Search the web and extract page content via the user's personal SearXNG instance (mcp-searxng extension). Use whenever the task needs current information, facts not in training data, or content from a specific URL.
---

Vendored from goose's builtin `web-search` skill and adapted for this machine:
web search goes through the personal SearXNG instance exposed by the
`mcp-searxng` extension — not DuckDuckGo, Tavily, or direct scraping.

## Search

Primary — the `mcp-searxng` extension:

- `searxng_web_search` — the main search tool. The query parameter is
  exactly `query` (not `prompt`/`q`). Useful knobs:
  - `num_results` (1-20), `pageno` (paginate), `pages` (1-5 concurrent pages)
  - `time_range` (day/week/month/year) and `language` to narrow scope
  - `categories` / `engines` to steer which backends answer
  - `min_score` to filter weak results
  - `result_detail=compact` for title/url/snippet only
- `searxng_search_suggestions` — autocomplete; use to refine vague or
  partial queries before searching.
- `searxng_instance_info` — check enabled categories/engines when a search
  comes back empty or seems off.

Guidance:
- Use multiple related keywords/synonyms per search; prefer 2-3 angled
  searches over one broad one.
- Apply `time_range`/`language`/`min_score` to tighten results.

Fallback — only if `mcp-searxng` is disabled or unreachable:

```bash
uvx ddgs text -q "your query here" -m 5
```

(requires `uv`)

## Extract page content

Primary — `web_url_read` from the same extension:

- Returns readable content: HTML → markdown, JSON pretty-printed, YAML/TOML/
  XML as fenced text, PDF text extraction.
- Paginate large pages with `startChar` / `maxLength`.
- `readHeadings: true` lists all headings first; `section` extracts the
  content under a specific heading; `paragraphRange` for specific ranges.

Fallback (mcp-searxng unavailable) — direct fetch to a temp file:

```bash
url="https://example.com"
tmpfile=$(mktemp /tmp/page-XXXXXX)
curl -sL --max-time 15 -A "Mozilla/5.0" "$url" | uvx html2text --ignore-links > "$tmpfile" 2>/dev/null
wc -c "$tmpfile"
head -c 15000 "$tmpfile"
```

If the page is larger than 15 000 characters, show both head and tail so the
user can decide whether to read the full file:

```bash
echo "--- HEAD ---"; head -c 7500 "$tmpfile"
echo; echo "--- TAIL ---"; tail -c 7500 "$tmpfile"
echo; echo "(Full content saved to $tmpfile)"
```

## Rules

- Always quote search queries to avoid shell word-splitting.
- Respect robots.txt for scraping; do not hammer a host with repeated requests.
- Never send authentication cookies or session tokens to external URLs.
- If a page returns a login wall or CAPTCHA, report the URL and stop; do not
  attempt to bypass it.
