# GitHub release feeds: filtering pre-releases

## Feed facts

- GitHub's `releases.atom` carries NO pre-release flag: there is no "Pre-release" text in entry content. The only signal is the version string in the entry title (e.g. `27.0.0-alpha.0.2.0 (Alpha)`, `v2.0.0-rc.1`, `1.4.2-canary.123`). Drafts never appear in the feed.
- Verify per project: fetch the feed and inspect the `<title>` lines before writing a rule; naming conventions vary.

## Recipe (miniflux per-feed block rule)

Starting regex — tune per feed:

```
EntryTitle=(?i)(\b(alpha|beta|canary|nightly|dev|preview|prerelease|unstable|experimental|snapshot)\b|pre-release|\brc[.\- ]?\d)
```

- Word boundaries keep stable names safe ("Developer", "orca"); `\brc[.\- ]?\d` covers `-rc.1` and `-rc1` without matching "orca".
- Before recommending, test the pattern against real `<title>` lines from the feed, including BOTH pre-release and stable names — that catches missing suffix words (e.g. `dev`) and false positives in one pass.
- Apply under each feed's Entry filtering rules → Block rules (miniflux ≥ 2.2.10).
- New entries only: pre-releases already in the inbox stay.

## RSSHub notes

- Upstream RSSHub has REMOVED the `github/releases` route from master (verified via the repo file tree) — do not recommend it for fresh self-hosted instances; older instances may still ship it.
- The repo is `DIYgod/RSSHub` (not DIYIDOCs, not RSSNext). Route source lives under `lib/routes/<namespace>/`; check route existence via the GitHub API `git/trees/<branch>?recursive=1` (one call, grep paths) — faster than probing a live instance.
- docs.rsshub.app is a client-rendered SPA behind a WAF: plain curl 403s, browser-UA curl gets only the shell page. Verify routes from repo source, not the docs site.
