// Regression tests for the self-review settle gates: the churn filter fix
// (root-level .pi/ porcelain lines used to dodge the (^|/) anchor because of
// the "XY " status prefix) and the task-answer handoff helper.
// Run: node --test home-manager/king/pi/extensions/self-review/churn.test.ts
// (pass the test FILE — `node --test <dir>/` fails MODULE_NOT_FOUND on node 24)
import test from "node:test";
import assert from "node:assert/strict";
import { CHURN, pathOf, lastAssistantText } from "./index.ts";

const isChurn = (line: string): boolean =>
  CHURN.some((re) => re.test(pathOf(line)));

test("churn filter catches root-level and nested churn", () => {
  assert.ok(isChurn(" M .pi/tasks/log.txt"));
  assert.ok(isChurn("?? .pi/"));
  assert.ok(isChurn("?? .pi/foo.json"));
  assert.ok(isChurn(" M home/x/.pi/y"));
  assert.ok(isChurn(" M etc/cosmic-settings.json"));
  assert.ok(isChurn("R  a/old.ts -> b/.pi/new.ts"));
});

test("churn filter spares real changes", () => {
  assert.ok(!isChurn(" M src/foo.ts"));
  assert.ok(!isChurn("A  INDEX.md"));
  assert.ok(!isChurn(" M home-manager/king/pi/soul/soul.md"));
});

test("lastAssistantText finds the newest non-empty assistant text in the window", () => {
  const branch = [
    { type: "message", message: { role: "user", content: "do the thing" } },
    {
      type: "message",
      message: { role: "assistant", content: [{ type: "toolCall", name: "bash" }] },
    },
    {
      type: "message",
      message: { role: "assistant", content: [{ text: "partial " }, { type: "toolCall" }] },
    },
    { type: "message", message: { role: "assistant", content: "" } },
    { type: "message", message: { role: "assistant", content: "the answer" } },
    { type: "custom_message", customType: "self-review-nudge", content: "nudge" },
  ];
  assert.equal(lastAssistantText(branch, 0), "the answer");
  assert.equal(lastAssistantText(branch, 5), ""); // window opens after the answer
});

test("lastAssistantText skips whitespace-only and falls back to older text", () => {
  const branch = [
    { type: "message", message: { role: "assistant", content: "older" } },
    { type: "message", message: { role: "assistant", content: [{ text: "  " }] } },
  ];
  assert.equal(lastAssistantText(branch, 0), "older");
});