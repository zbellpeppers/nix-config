---
name: context7-docs
description: "Look up current documentation and code examples for programming libraries and frameworks via the context7 MCP tools. Trigger signals: 'library docs', 'API reference for X', 'how do I use <library>', 'up-to-date docs', framework/library questions where training data may be stale. Not for nixpkgs/NixOS (use mcp-nixos) or the pi harness (local docs)."
---

# context7-docs

Query live, version-accurate documentation for any programming library via the
`mcp__context7__*` MCP tools. Use it whenever a question about a
library/framework's API could be answerable from training data that is now
stale — prefer it over guessing.

## When to Use

- "How do I do X in <library>?" where X is API-specific (options, config
  keys, event names, code patterns).
- The project pins a library version and behavior may differ from what you
  remember.
- Trigger signals: 'library docs', 'API reference', 'context7',
  'up-to-date docs for X'.

Not for: nixpkgs/NixOS/packages/options (skill `mcp-nixos`), the pi harness
itself (local docs under the pi-coding-agent install), or general
programming concepts that don't depend on a specific library's current API.

## Procedure

1. **Resolve the library ID first** (required before querying, unless the
   user already gives one in `/org/project` form):
   `mcp__context7__resolve_library_id` with `query` (what you're trying to
   accomplish — used for ranking) and `libraryName` (the OFFICIAL name with
   proper punctuation: "Next.js" not "nextjs", "Three.js" not "threejs").
   Pick the best match by: name similarity (exact matches first), source
   reputation (High/Medium preferred), code-snippet count, benchmark score.
2. **Query the docs**: `mcp__context7__query_docs` with the `libraryId`
   (`/org/project`) and a `query` scoped to ONE concept. Pass `language`
   when the user's stack is known (ranks matching examples first) and
   `version` when the project pins one (package.json, lockfile, "Next.js
   14") — it serves that version's docs and says which one it served.
3. Answer from the returned docs + examples; cite the library/version when
   the answer is non-obvious.

## Pitfalls

- **One concept per query.** A question spanning several distinct concepts
  gets one call each — don't combine "routing and auth and caching" into a
  single query.
- **Call caps**: max 3 `resolve_library_id` and max 3 `query_docs` calls per
  question. If you can't find it in 3, use the best result you have and say
  so.
- Ambiguous library name with no good match → ask the user which package
  they mean; don't guess with a best-match.
- Don't put secrets, credentials, or proprietary code into the `query`
  field — it is sent to the Context7 API.

## Verification

- The response names the library (and version, if requested) it served.
- Code examples match the user's language and the resolved version.
