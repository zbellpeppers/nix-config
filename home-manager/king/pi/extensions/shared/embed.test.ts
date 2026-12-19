// Unit tests for the shared embedder pipeline.
// Run: node --test home-manager/king/pi/extensions/shared/embed.test.ts
import test from "node:test";
import assert from "node:assert/strict";
import {
  cosine,
  createEmbedder,
  lexicalOverlap,
  scorePair,
  terms,
} from "./embed.ts";

function stubFetch(
  vectors: Record<string, number[]>,
  calls: string[][],
): typeof fetch {
  return (async (_url: any, init: any) => {
    const body = JSON.parse(init.body);
    calls.push(body.input);
    return {
      ok: true,
      status: 200,
      json: async () => ({
        data: body.input.map((text: string, i: number) => ({
          index: i,
          embedding: vectors[text] ?? [0, 1],
        })),
      }),
    } as any;
  }) as typeof fetch;
}

const VECTORS: Record<string, number[]> = {
  "query: nix rebuild": [1, 0],
  "passage: nix rebuild switch": [1, 0],
  "passage: unrelated cooking recipes": [0, 1],
};

test("rank scores cosine plus lexical bonus, best first", async () => {
  const calls: string[][] = [];
  const embedder = createEmbedder({
    url: "http://embed.test/v1/embeddings",
    model: "test-embed",
    fetchImpl: stubFetch(VECTORS, calls),
  });
  const scores = await embedder.rank("nix rebuild", [
    "nix rebuild switch",
    "unrelated cooking recipes",
  ]);
  assert.ok(scores[0] > scores[1], `expected ${scores} ordered`);
  // cosine 1 + lexical bonus (2/2 query terms hit) = 1.2
  assert.equal(scores[0], 1.2);
});

test("rank caches passages across calls (query re-embeds only)", async () => {
  const calls: string[][] = [];
  const embedder = createEmbedder({
    url: "http://embed.test/v1/embeddings",
    model: "test-embed",
    fetchImpl: stubFetch(VECTORS, calls),
  });
  await embedder.rank("nix rebuild", ["nix rebuild switch"]);
  const before = calls.length;
  await embedder.rank("nix rebuild", ["nix rebuild switch"]);
  // Second call: only the query embed, no passage batch.
  assert.equal(calls.length, before + 1);
  assert.deepEqual(calls[calls.length - 1], ["query: nix rebuild"]);
});

test("embed chunks above the batch size", async () => {
  const calls: string[][] = [];
  const embedder = createEmbedder({
    url: "http://embed.test/v1/embeddings",
    model: "test-embed",
    batch: 2,
    fetchImpl: stubFetch({}, calls),
  });
  const vecs = await embedder.embed(["a", "b", "c"]);
  assert.equal(vecs.length, 3);
  assert.deepEqual(calls.map((c) => c.length), [2, 1]);
});

test("embed retries a 429 then succeeds", async () => {
  let attempts = 0;
  const fetchImpl = (async () => {
    attempts++;
    if (attempts === 1) return { ok: false, status: 429, json: async () => ({}) } as any;
    return {
      ok: true,
      status: 200,
      json: async () => ({ data: [{ index: 0, embedding: [1, 0] }] }),
    } as any;
  }) as typeof fetch;
  const embedder = createEmbedder({
    url: "http://embed.test/v1/embeddings",
    model: "test-embed",
    backoffBaseMs: 1,
    fetchImpl,
  });
  assert.deepEqual(await embedder.embed(["x"]), [[1, 0]]);
  assert.equal(attempts, 2);
});

test("embed throws on a non-429 error", async () => {
  const fetchImpl = (async () => ({
    ok: false,
    status: 500,
    json: async () => ({}),
  })) as any;
  const embedder = createEmbedder({
    url: "http://embed.test/v1/embeddings",
    model: "test-embed",
    fetchImpl,
  });
  await assert.rejects(() => embedder.embed(["x"]), /embedder HTTP 500/);
});

test("scorePair: additive default, convex blend, stopword filter", () => {
  const q = [1, 0];
  const p = [1, 0];
  // cosine 1 + 0.2 * lexical(2/2) = 1.2 (current production formula)
  assert.deepEqual(scorePair(q, p, "nix rebuild", "nix rebuild switch"), {
    cosine: 1,
    lexical: 1,
    score: 1.2,
  });
  // convex: 0.8*1 + 0.2*1 = 1.0
  assert.equal(
    scorePair(q, p, "nix rebuild", "nix rebuild switch", { blend: "convex" })
      .score,
    1,
  );
  // stopword-filtered: 'the' dropped from query terms, lexical stays 1
  assert.equal(
    scorePair(q, p, "the nix rebuild", "nix rebuild", {
      filterStopwords: true,
    }).lexical,
    1,
  );
  // bonus 0: pure cosine
  assert.equal(scorePair(q, p, "nix rebuild", "nix rebuild", { lexicalBonus: 0 }).score, 1);
});

test("rank honours cfg.scoring (bonus 0 = pure cosine)", async () => {
  const calls: string[][] = [];
  const embedder = createEmbedder({
    url: "http://embed.test/v1/embeddings",
    model: "test-embed",
    scoring: { lexicalBonus: 0 },
    fetchImpl: stubFetch(VECTORS, calls),
  });
  const scores = await embedder.rank("nix rebuild", ["nix rebuild switch"]);
  assert.equal(scores[0], 1); // cosine only, no lexical bonus
});

test("cosine / terms / lexicalOverlap basics", () => {
  assert.equal(cosine([1, 0], [1, 0]), 1);
  assert.equal(cosine([1, 0], [0, 1]), 0);
  assert.equal(cosine([0, 0], [1, 0]), 0);
  assert.deepEqual(terms("Nix-Rebuild, done! a ok"), ["nix", "rebuild", "done"]);
  assert.equal(lexicalOverlap(["nix", "rebuild"], "nix rebuild switch"), 1);
  assert.equal(lexicalOverlap(["nix", "rebuild"], "cooking"), 0);
  assert.equal(lexicalOverlap([], "anything"), 0);
});