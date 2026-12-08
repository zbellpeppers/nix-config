#!/usr/bin/env node
// king patch (nix-config modules/pi-subagents) — "defer-wake-while-busy".
//
// Problem: pi-subagents delivers async completion wakes via
// pi.sendMessage(msg, { triggerTurn: true }). While the parent is mid-run,
// pi core routes that through agent.steer() — a user-role message injected
// between tool results inside the running tool loop. Weak models (qwen4exp
// on radiance) lose turn tracking when user-role messages interleave with
// tool calls: they conclude the user is resending messages and restart the
// task every turn (diagnosed 2026-12-08, session 01a25588).
//
// Fix: hold the wake while the parent is busy and release it as a clean idle
// wake run once the parent settles. pi-subagents' own bookkeeping keeps the
// notice tracked (we return false, so it stays in unstartedWakes and is
// shutdown-persisted/replayed); the silent-wake reminder handler drops the
// held notice from unansweredCompletions on its own (it is not yet in
// contextMessages), which is the desired outcome — no bogus reminder.
//
// The patch targets the rollup BUNDLE (what actually runs; src/ is reference
// source only). Chunk filenames are rollup-hashed and change between upstream
// releases, so the chunk is located by content, not name. Every replacement
// asserts exactly one match: a failed assertion means upstream reshaped
// createParentWake — rebase this script, do not relax the assertions.

import { readFileSync, writeFileSync, readdirSync } from "node:fs";
import { join } from "node:path";

const bundleDir = process.argv[2] ?? "bundle";

const files = readdirSync(bundleDir).filter((f) => f.endsWith(".js"));
const hits = files.filter((f) =>
  readFileSync(join(bundleDir, f), "utf8").includes(
    "function createParentWake(pi, now = Date.now) {",
  ),
);
if (hits.length !== 1) {
  console.error(
    `defer-wake-while-busy: expected exactly 1 bundle file defining createParentWake, found ${hits.length} — upstream shape changed; rebase the patch`,
  );
  process.exit(1);
}

const file = join(bundleDir, hits[0]);
let src = readFileSync(file, "utf8");

const replacements = [
  // A: held-wake state + release machinery + settle subscription
  [
    `  let ctx;
  let session;
  let held = false;
  let deferred = false;
`,
    `  let ctx;
  let session;
  let held = false;
  let deferred = false;
  // king patch (defer-wake-while-busy): wakes held while the parent is
  // mid-run instead of being steered into the tool loop; released as idle
  // wake runs once the parent settles. See nix-config
  // modules/pi-subagents/defer-wake-while-busy.mjs.
  let heldWakes = [];
  let wakeReleaseTimer;
  const WAKE_RELEASE_POLL_MS = 250;
  const WAKE_RELEASE_MAX_POLLS = 24;
  const releaseHeldWakes = () => {
    const batch = heldWakes;
    heldWakes = [];
    for (const wake of batch) {
      try {
        if (held) {
          // User aborted the parent turn: append without a wake run so the
          // notice is reported at the user's next prompt.
          pi.sendMessage(wake.message, { triggerTurn: false });
          continue;
        }
        reservation().sentAt = now();
        pi.sendMessage(wake.message, wake.options);
      } catch {
        // stale session context; pi-subagents' unstarted-wake bookkeeping
        // still holds the notice and replays it at the next start
      }
    }
  };
  const scheduleWakeRelease = (pollsLeft) => {
    if (wakeReleaseTimer !== void 0) return;
    wakeReleaseTimer = setTimeout(() => {
      wakeReleaseTimer = void 0;
      if (!heldWakes.length) return;
      let idle;
      try {
        idle = ctx !== void 0 && ctx.isIdle();
      } catch {
        return;
      }
      if (!idle || (session && compactionInProgress(session.manager))) {
        // past the poll budget a run is still active; its own agent_settled
        // reschedules the release
        if (pollsLeft > 1) scheduleWakeRelease(pollsLeft - 1);
        return;
      }
      releaseHeldWakes();
    }, WAKE_RELEASE_POLL_MS);
  };
  pi.on("agent_settled", () => {
    if (heldWakes.length) scheduleWakeRelease(WAKE_RELEASE_MAX_POLLS);
  });
`,
  ],
  // B: sendMessage busy branch — hold instead of steering
  [
    `      if (ctx.isIdle()) reservation().sentAt = now();
      pi.sendMessage(message, options);
      return false;
    },
`,
    `      if (!ctx.isIdle()) {
        // king patch (defer-wake-while-busy): never steer a user-role notice
        // into a running tool loop — hold it and release as an idle wake run
        // when the parent settles.
        heldWakes.push({ message, options });
        scheduleWakeRelease(WAKE_RELEASE_MAX_POLLS);
        return false;
      }
      reservation().sentAt = now();
      pi.sendMessage(message, options);
      return false;
    },
`,
  ],
  // C: isPending accounts for held wakes
  [
    `    isPending: () => reservation().sentAt !== void 0 && (reserved() || !ctx.isIdle()),
`,
    `    isPending: () => heldWakes.length > 0 || reservation().sentAt !== void 0 && (reserved() || !ctx.isIdle()),
`,
  ],
  // D: bindSession drops held wakes belonging to the previous binding
  [
    `    bindSession(context) {
      ctx = context;
      session = { manager: context.sessionManager, id: context.sessionManager.getSessionId() };
      held = deferred = false;
    },
`,
    `    bindSession(context) {
      ctx = context;
      session = { manager: context.sessionManager, id: context.sessionManager.getSessionId() };
      held = deferred = false;
      // king patch: held wakes belong to the previous binding; the
      // unstarted-wake bookkeeping persists/replays them (non-reload exits).
      if (wakeReleaseTimer !== void 0) {
        clearTimeout(wakeReleaseTimer);
        wakeReleaseTimer = void 0;
      }
      heldWakes = [];
    },
`,
  ],
];

for (const [oldText, newText] of replacements) {
  const count = src.split(oldText).length - 1;
  if (count !== 1) {
    console.error(
      `defer-wake-while-busy: anchor matched ${count} times (expected 1) in ${hits[0]}: ${JSON.stringify(oldText.slice(0, 80))}… — upstream changed createParentWake; rebase the patch`,
    );
    process.exit(1);
  }
  src = src.replace(oldText, newText);
}

writeFileSync(file, src);
console.log(`defer-wake-while-busy: patched ${hits[0]}`);