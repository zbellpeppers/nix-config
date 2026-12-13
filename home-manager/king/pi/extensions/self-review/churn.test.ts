// Regression tests for the self-review settle gates: the churn filter fix
// (root-level .pi/ porcelain lines used to dodge the (^|/) anchor because of
// the "XY " status prefix).
// Run: node --test home-manager/king/pi/extensions/self-review/churn.test.ts
// (pass the test FILE — `node --test <dir>/` fails MODULE_NOT_FOUND on node 24)
import test from "node:test";
import assert from "node:assert/strict";
import { CHURN, pathOf } from "./index.ts";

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
