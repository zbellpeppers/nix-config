---
name: pi-memory-mem0
description: "Use when maintaining pi's mem0 semantic memory (pi-memory-mem0 extension): /mem0 commands, mem0_memory tool, embedded-mode config, the llama-cpp embedder, or chain-testing mem0ai from node. Trigger signals: '/mem0 status', 'mem0 not recalling', 'mem0_memory', 'pi-memory-mem0', 'memory capture/recall not working', 'better-sqlite3 in pi'."
---

# pi-memory-mem0

Mem0 semantic memory for pi on king. Wired in `home-manager/king/pi/default.nix`
(`packages` + `extensions` pair, config block under `settings`).

## Current machine config

- `mode: "embedded"` — fully local, no Mem0 Cloud.
- `oss.llm` — provider `radiance`, model `qwen`. **Pinned on purpose**: the
  extension resolves `oss.llm` once at extension init from static config +
  pi's model registry. There is no "use the current session model" option
  (checked in v0.1.46 source, `dist/provider.js _buildConfig`). Extraction is
  a background job; a fixed model is the norm.
- `oss.embedder` — `provider: "openai"` pointed at the llama-cpp sidecar
  `http://127.0.0.1:9931/v1`, model `qwen3-embedding`, dummy `apiKey`
  (`"llama.cpp"` is fine — the local server ignores it).
- `oss.vectorStore` — `provider: "memory"` (SQLite), `dimension: 1024`
  (matches Qwen3-Embedding-0.6B; probe with a
  `curl .../v1/embeddings` if the model ever changes). Default dbPath
  `~/.pi/agent/memories/mem0-vectors.db`.
- `better-sqlite3` (`^12.6.2`, mem0ai's peer dep) is declared in the repo's
  `packages` list. Pi **suppresses automatic peer-dep installation** for
  managed npm packages, so without that entry the embedded store breaks with
  `Cannot find package 'better-sqlite3'` on every extension reinstall.
- `userId: "zachary"`, `memoryMode: "hybrid"`.

## mem0ai SDK quirks (v3.x, from trial and error)

- Root export: `Memory` is a **type only**; `MemoryClient` is the *platform*
  client and throws `Mem0 API key is required` for embedded setups.
- The embedded/OSS client lives in the `mem0ai/oss` subpath (exports `Memory`).
  From a script outside the package dir, `require('<abs>/mem0ai/oss')` fails
  (exports-map resolution) — require
  `~/.pi/agent/npm/node_modules/mem0ai/dist/oss/index.js` directly.
- `add()` takes a top-level `userId`, but `search()` does **not** — pass
  `filters: { user_id: "..." }` (snake_case; needs at least one of
  `user_id` / `agent_id` / `run_id`).
- The `mem0_memory` tool's **replace** matches the **exact** stored entry
  text — an approximate quote fails with
  `No entry matched '<text>'`. Fetch the entry verbatim (search) and pass
  it as oldText, or add the corrected entry and leave the stale one.
- `better-sqlite3` v13 ships **prebuilt binaries** in the npm tarball
  (prebuildify) — no node-gyp step, nothing to add from nixpkgs. If a future
  version breaks, verify with
  `node -e "require('better-sqlite3')"` under the profile's node.

## Verification

1. **Chain test without a fresh pi session**: a standalone node script that
   requires `mem0ai/dist/oss/index.js` with the same llm/embedder config
   (resolve the radiance key from `/run/agenix/radiance_api_key` in-process —
   never print it), a throwaway `dbPath`, then `add` + `search`. Proves
   radiance extraction + llama-cpp embeddings + SQLite in one shot (~3s).
2. **In-pi**: `/mem0 status` in a **new** session — a running session never
   sees a newly installed extension (extensions load at session start).
3. Config edits reach the live `settings.json` only after
   `./rebuild.sh` + `systemctl --user restart pi-web`.
