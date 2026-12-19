// Mock-ExtensionAPI harness for the settle-time gates.
// Run: node --test home-manager/king/pi/extensions/self-review/index.test.ts
// (HOME is pointed at a scratch dir before import so the watermark file
// lands there, never in the real ~/.pi/agent.)
import test from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const home = mkdtempSync(join(tmpdir(), "self-review-test-home-"));
process.env.HOME = home;
delete process.env.PI_BG_DELEGATE_TASK_ID;
delete process.env.PI_FUSION_SOURCE_POLICY_PATH;

const { default: selfReview } = await import("./index.ts");

type Handler = (event: any, ctx: any) => Promise<any>;

function loadHandler() {
  const handlers = new Map<string, Handler>();
  selfReview({
    on: (name: string, fn: Handler) => handlers.set(name, fn),
  } as any);
  const handler = handlers.get("agent_before_settle");
  assert.ok(handler, "agent_before_settle handler registered");
  return handler!;
}

const msg = (role: string, content: string, extra: any = {}) => ({
  type: "message",
  message: { role, content, ...extra },
});
const nudgeEntry = (customType: string, content: string) => ({
  type: "custom_message",
  customType,
  display: true,
  content,
});

function ctxFor(branch: any[], cwd: string) {
  return {
    sessionManager: {
      getBranch: () => branch,
      getSessionFile: () => join(home, "session.jsonl"),
      getCwd: () => cwd,
    },
    cwd,
  };
}

function dirtyRepo() {
  const dir = mkdtempSync(join(tmpdir(), "self-review-git-"));
  execFileSync("git", ["init", "-q", dir]);
  writeFileSync(join(dir, "change.txt"), "uncommitted\n");
  return dir;
}

test("gate 1 fires after the interval with a correction signal", async () => {
  const handler = loadHandler();
  const branch = [
    msg("user", "please do the thing"),
    msg("user", "don't do that, use the other way"),
    ...Array.from({ length: 21 }, () => msg("assistant", "working...")),
  ];
  const result = await handler({ entries: [] }, ctxFor(branch, "/tmp"));
  assert.equal(result?.continue, true);
  assert.equal(result.entries.length, 1);
  assert.equal(result.entries[0].customType, "self-review-nudge");
});

test("gate 1 stays quiet below the interval", async () => {
  const handler = loadHandler();
  const branch = [
    msg("user", "don't do that"),
    ...Array.from({ length: 5 }, () => msg("assistant", "working...")),
  ];
  assert.equal(await handler({ entries: [] }, ctxFor(branch, "/tmp")), undefined);
});

test("gate 1 stays quiet without learning signals", async () => {
  const handler = loadHandler();
  const branch = [
    msg("user", "please do the thing"),
    msg("user", "thanks"),
    ...Array.from({ length: 25 }, () => msg("assistant", "working...")),
  ];
  assert.equal(await handler({ entries: [] }, ctxFor(branch, "/tmp")), undefined);
});

test("gate 2 fires on completion phrasing with a dirty tree", async () => {
  const handler = loadHandler();
  const branch = [
    msg("user", "fix the thing"),
    msg("assistant", "All done — tests pass."),
  ];
  const result = await handler({ entries: [] }, ctxFor(branch, dirtyRepo()));
  assert.equal(result?.continue, true);
  assert.equal(result.entries[0].customType, "git-commit-nudge");
  assert.match(result.entries[0].content, /\[nudge:[0-9a-f]{16}\]/);
});

test("gate 2 dedups the same changeset after the interval", async () => {
  const handler = loadHandler();
  const cwd = dirtyRepo();
  const first = [
    msg("user", "fix the thing"),
    msg("assistant", "All done — tests pass."),
  ];
  const fired = await handler({ entries: [] }, ctxFor(first, cwd));
  assert.equal(fired?.continue, true);
  // 8+ assistant turns after the nudge, completion phrasing again, same tree.
  const branch = [
    ...first,
    fired.entries[0],
    ...Array.from({ length: 8 }, () => msg("assistant", "still done.")),
  ];
  assert.equal(await handler({ entries: [] }, ctxFor(branch, cwd)), undefined);
});

test("capture region excludes gate 2: completion text after a review nudge does not fire", async () => {
  const handler = loadHandler();
  const branch = [
    msg("user", "fix the thing"),
    nudgeEntry("self-review-nudge", "capture this window"),
    msg("assistant", "All done — tests pass."),
  ];
  assert.equal(
    await handler({ entries: [] }, ctxFor(branch, dirtyRepo())),
    undefined,
  );
});

test("a completed capture stamps the watermark", async () => {
  const handler = loadHandler();
  const branch = [
    msg("user", "please do the thing"),
    msg("user", "don't do that, use the other way"),
    ...Array.from({ length: 21 }, () => msg("assistant", "working...")),
    nudgeEntry("self-review-nudge", "capture this window"),
    msg("assistant", "Self-review did not result in any necessary changes."),
  ];
  await handler({ entries: [] }, ctxFor(branch, "/tmp"));
  const watermark = join(home, ".pi", "agent", "self-review-watermarks.json");
  assert.ok(existsSync(watermark), "watermark file written");
  const parsed = JSON.parse(readFileSync(watermark, "utf8"));
  assert.equal(parsed.version, 2);
  assert.equal(Object.keys(parsed.watermarks).length, 1);
});