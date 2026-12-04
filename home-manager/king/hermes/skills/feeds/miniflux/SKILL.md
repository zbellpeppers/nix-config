---
name: miniflux
description: "Use when managing miniflux feeds, filters, or rsshub routes."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [miniflux, rsshub, rss]
---

# Miniflux feed management

## When to Use

Managing the user's RSS setup: adding/editing miniflux feeds, filtering entries
(pre-releases, spam, categories), bulk feed operations, or choosing between
miniflux-native features and rsshub bridge routes.

## Instance

- The user runs miniflux + a self-hosted rsshub. Neither lives in nix-config, and neither runs on king (no local containers): the instance URL and API token are NOT in the repo — ask before acting, never guess.
- For bulk changes across many feeds, use the miniflux REST API (token from UI → Settings → API) instead of clicking through the web UI.

## Filtering (prefer native)

- For entry-level filtering, prefer miniflux-native entry filtering rules (≥ 2.2.10) over re-pointing feed URLs at rsshub routes: per-feed, RE2-based, and needs no route support on the bridge.
- Syntax: one rule per line, `FieldName=RegEx` (RE2). Fields: EntryTitle, EntryURL, EntryCommentsURL, EntryContent, EntryAuthor, EntryTag, EntryDate. Rules are set per feed (feed page) or globally (Settings page). Processing order: global block → feed block → global keep → feed keep; the processor stops at the first match.
- The UI validator is stricter than the runtime parser: it splits the box on newlines, requires each line to *start* with the field name, and does NO trimming and skips NO blank lines. A leading blank line, space, or invisible char from a paste → "rule #1 is missing a valid field name"; a trailing newline → the same error as "rule #2". Fix: fully empty the box, paste, press Home and confirm the cursor is exactly on the first character, and confirm there is no empty trailing line. When this error appears, suspect paste whitespace before suspecting the rule syntax.
- Block rules only affect NEWLY fetched entries — entries already in the inbox stay; mark-as-read them separately if the user wants them gone.
- Docs: https://miniflux.app/docs/rules.html

## Reference

- `references/github-release-feeds.md` — filtering pre-releases/canary/dev out of GitHub `releases.atom` feeds; current RSSHub route status.
