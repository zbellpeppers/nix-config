---
name: goose-doc-guide
description: Reference goose documentation to create, configure, or explain goose-specific features like recipes, extensions, sessions, and providers. You MUST read the relevant goose docs before answering. You MUST NOT rely on training data or assumptions for any goose-specific fields, values, names, syntax, or commands.
---

Vendored from goose's builtin `goose-doc-guide` skill and adapted for this
machine (the `{{GOOSE_DOCS_ROOT}}` placeholder only applies to the builtin,
so the docs root is hardcoded here).

Use this skill when working with **goose-specific features**:
- Creating or editing recipes
- Configuring extensions or providers
- Explaining how goose features work
- Any goose configuration or setup task

Do NOT use this skill for:
- General coding tasks unrelated to goose
- Running existing recipes (just run them directly)

The docs root is `https://goose-docs.ai`. Everything below refers to it as
`<docs-root>`.

## Accessing the docs

Prefer the `goosedocs` extension when it is active:

- `search_goose_documentation` — semantic search across the docs; use this
  first to find the relevant pages.
- `fetch_goose_documentation` — fetch the full documentation.
- `fetch_generic_url_content` — fetch a specific doc page by URL
  (e.g. `<docs-root>/docs/guides/...`).
- `search_goose_code` — search the goose source code (useful for exact
  field/option names the docs don't spell out).

Without the extension, read the doc map from
`<docs-root>/goose-docs-map.md` and fetch pages from that root.

Context7 (complementary, discovery only — when active):

- `query-docs` with library ID `/websites/goose-docs_ai` — fast topical
  search over the official docs; result snippets include source URLs that
  name the exact pages. `/aaif-goose/goose` indexes the repo docs more
  broadly (source-level detail) if needed.
- Context7 serves indexed snapshots that can lag the live docs, and returns
  snippets rather than full pages. Use it only to locate relevant pages —
  then read the page itself from `<docs-root>` (via goosedocs or a direct
  fetch) before citing or verifying against it.

## Steps (COMPLETE ALL BEFORE RESPONDING)
1. **Read official docs**
   - (Optional discovery) If Context7 is active, run `query-docs` with
     library ID `/websites/goose-docs_ai` for the user's topic first; the
     source URLs in its results name the relevant pages and can be fetched
     directly from `<docs-root>` alongside the doc-map flow below.
   - Read the doc map from `<docs-root>/goose-docs-map.md`
   - Search the doc map for pages relevant to the user's topic and get the
     paths for these pages
   - Use the EXACT paths from the doc map. For example:
     - If doc map shows: `docs/guides/sessions/session-management.md`
     - Read: `<docs-root>/docs/guides/sessions/session-management.md`
   - Do NOT modify or guess paths.
   - **ONLY read paths that are explicitly listed in the doc map - do not
     guess or infer paths**
   - Read multiple docs in parallel and save to temp files
   - Use the temp files for subsequent searches instead of re-reading

2. **Create/modify content**
   - For goose configuration files:
      - Consult schema/field reference documentation first
      - **Search the docs to extract the complete schema for each element you
        plan to use**
      - Extract example snippets to understand usage patterns
      - Create your configuration based on reference specs, following example
        patterns
      - **⚠️ STOP: Before showing the user, verify output content MUST match
        the schema and reference in the goose official documentation:**
         - [ ] Field names match exactly as shown in docs
         - [ ] Required fields/properties are present
         - [ ] Value formats match examples (YAML/JSON syntax, data types, etc.)
      - **If ANY verification fails, revise and repeat this step until ALL
        verifications pass**
      - **DO NOT present unverified output to the user**

3. **MANDATORY VERIFICATION - CHECK ALL THESE ITEMS BEFORE STEP 4**
   Before writing your final answer:
   - [ ] You MUST NOT rely on training data or assumptions for any
         goose-specific fields, values, names, syntax, or commands.
   - [ ] **Did you include "How to Use", CLI commands, or usage instructions?**
      - If YES and user didn't ask for it → **REMOVE IT NOW**
      - If YES and user asked for it → verify exact commands from the docs
        before including
   - [ ] List all goose-specific items in your answer (commands, fields,
         syntax, values, how to use, explanations, etc.)
   - [ ] For each item, verify it is correct according to the docs. If not
         found, either read the relevant docs NOW and verify, or remove it
         (if user asked for it, state "I could not find documentation for [X]").

4. **Provide your answer and include a "Verification Completed" section**
   - For EACH goose-specific item in the response, cite the specific doc file
     where you verified it

5. **List documentation links**
   - Only include docs actually used
   - Always link to the canonical site `https://goose-docs.ai/`, even if you
     read the docs from a local path or HTTP(S) mirror. Never expose local
     filesystem paths.
   - Remove `.md` suffix from URLs
   - Example: If you read `docs/guides/sessions/session-management.md`, list
     it as `https://goose-docs.ai/docs/guides/sessions/session-management`
