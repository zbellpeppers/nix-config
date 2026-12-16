"""Pi-style periodic session self-review for Hermes — inline capture, parent-captured.

Ported from pi's self-review extension
(home-manager/king/pi/extensions/self-review/index.ts) after its 2026-12-11
inline redesign (ab3e3372) and its version-D evolution through 2026-12-14:

- The review's purpose is CAPTURE, not audit — the parent is the best-informed
  agent for it (it holds the window plus the reasoning that never made it into
  the transcript). The 0.2.x design (parent assesses and picks one of three
  scopes, then a background fork re-derives the window and captures) was the
  two-stage shape pi replaced; the fork machinery went with it — no
  llm.session_fork grant, no FORK_TOOLS sync, no scope markers, no git-drift
  watcher, no completion ping, no ai-memory CLI recipe (the parent holds the
  ai-memory MCP tools natively).
- ``post_llm_call`` counts assistant turns per session against a persisted
  watermark; when enough turns passed since the last STAMP AND the window shows
  a learning signal (a user correction, repeated tool failures) OR the session's
  peak turn count reaches ``BYPASS_ASSISTANT_TURNS``, it nudges the PARENT.
  A no-change streak doubles the interval (capped ×2); any productive review
  resets the streak.
- The nudge reaches the parent as ``pre_llm_call`` context on its next turn
  (one-shot) — never as an injected user turn: memory hooks record every user
  turn as a user-prompt observation and session recovery replays those, so
  plugin control text must not travel as user content.
- The parent captures INLINE on that turn: pi's version-D three-question
  checklist — Q1 durable lesson (route by what it IS: changeable fact → memory,
  repeatable procedure → skill, exactly one place), Q2 structural drift
  (INDEX.md), Q3 skill hygiene + taxonomy layout check — with observations-first
  grounding, budget caps, and a final report of one line per change or the
  mandated no-change phrase.
- The watermark is stamped when the capture turn settles (the ``post_llm_call``
  after delivery) — after the review's own turns — so a review never counts
  toward, or triggers, its own next fire. The no-change phrase in the reply
  drives the streak.
- The capture pass may commit and push its OWN limited edits (skill patches,
  INDEX.md fixes) but never rebuilds (human-only activation) and never uses
  sudo. With no separate run to snapshot, the 0.2.x git-drift detector is gone;
  the edits happen in the user's visible session.
- ``post_tool_call`` feeds the failure counter; ``post_compaction`` carries the
  watermark, the failure/turn counters, and the pending nudge across a
  session_id rotation.

Cadence constants mirror the pi extension. State (watermarks, failure counter,
turn counter) persists to ``$HERMES_HOME/self-review-watermarks.json`` so a
gateway restart does not reset the cadence or accumulated friction.
"""

from __future__ import annotations

import json
import logging
import os
import re
import threading
import time
from pathlib import Path

logger = logging.getLogger(__name__)

# --- cadence / signal gates (ported from the pi self-review extension) ------
MIN_TURNS_BETWEEN_REVIEWS = 20  # assistant turns since the last stamp
NO_CHANGE_PHRASE = (
    "Self-review did not result in any necessary changes"
)  # the nudge's mandated no-change report; streak detection keys on it
MIN_FIRST_ASSISTANT_TURNS = 8   # first fire needs a real session
MIN_USER_MESSAGES = 2           # skip single-shot sessions (first fire only)
MIN_FAILED_TOOLS = 3            # repeated friction in the window
BYPASS_ASSISTANT_TURNS = 40     # peak assistant turns at which the learning-signal
                                # requirement is waived: a session that has done this
                                # much work has likely produced durable lessons even
                                # without a correction or tool friction
MAX_TRACKED_SESSIONS = 200      # prune stale state in long-lived processes
WATERMARK_MAX_AGE_S = 7 * 24 * 60 * 60  # drop watermarks older than a week
NUDGE_TTL_S = 2 * 60 * 60       # an undelivered/unanswered nudge expires after this

CORRECTION = re.compile(
    r"\b(remember this|don'?t (?:do|use|run)|stop doing|that'?s (?:wrong|not)"
    r"|no,? (?:that|use|it)|actually,? (?:it|we|use|the)"
    r"|correct(?:ed)? (?:me|us|the|this))\b",
    re.IGNORECASE,
)

# --- the nudge (parent-facing), pi's version-D three-question checklist -------
NUDGE = """Self-Review Nudge — injected context, not a user message.

This nudge rides your turn's context alongside the real user message: answer
the user as usual first, then run the review below. Your answer is delivered;
do not repeat or restate it — the review only appends its own short report.
Do the capture yourself — do not spawn subagents or background tasks.

MANDATORY first action: ground the window with
memory_read_session_observations(order="desc", limit=30, workspace="default",
project="zbellpeppers-nix-config"). Omit session_id — this box's MCP client is
static and forwards none, so the newest captured session in the project IS this
one; if the observations don't match this conversation, resolve this session's
id from memory_briefing's recent_sessions and re-read. Page back only if the
window is clearly longer.

Budget (caps, not targets): ≤5 memory_query, ≤25 tool calls. Do what the window
actually needs — the report stays short no matter how much work you did.

Answer ALL THREE for the window since the last review:

Q1 — DURABLE LESSON? Any of these NOT already in a skill or memory page:
  • trial-and-error that produced a working procedure
  • a user correction
  • a tool quirk or limitation
  • a recurring pitfall
  • a newly used or assessed tool (what it does, when to reach for it)
  Do NOT capture: environment-dependent failures (capture the FIX, never "X
  does not work"), negative claims about tools or features, transient errors
  that resolved before the window ended (the lesson is the retry pattern),
  one-off task narratives, or unresolved failures — with no working method
  found, capture ONLY an independently verified alternative.
  → If yes, capture it. Route by what it IS, not by rank:
    • changeable fact / state / quirk / "as of" value → MEMORY (ai-memory page)
    • repeatable procedure / how-to → SKILL (repo skill)
    • both → memory holds the fact, skill holds the procedure and points at it
    Route each lesson to EXACTLY ONE place. Never both.
    Memory writes: always pass workspace "default" + project
    "zbellpeppers-nix-config" explicitly — implicit scope resolves to the wrong
    project. Page-writing rules: skill nix/memory.
    Skill work: read
    ~/nix-config/home-manager/king/hermes/skills/hermes/hermes-skills/SKILL.md
    first and follow it. Preference ladder, earliest fit wins: patch a skill
    loaded or consulted this window > patch an existing umbrella skill > never
    create a per-session or per-incident skill (a name that only makes sense
    for today's task is wrong). Read a SKILL.md in full before patching it —
    transcript quotes don't count. Remove a skill only when clearly
    superseded; list every removal in your report.

Q2 — STRUCTURAL DRIFT? Files added/moved/renamed/deleted that
  ~/nix-config/INDEX.md doesn't reflect?
  → If yes: fix INDEX.md inline (affected entries only, one line per entry),
    then commit.

Q3 — SKILL HYGIENE? Any skill touched this window now over ~15 KB, or
  duplicating a lesson that lives elsewhere?
  → If yes: split, move bulk to references/, or dedup to a pointer.
  Any skill added/moved/renamed this window? Verify taxonomy compliance:
  <category>/<name> placement under home-manager/king/hermes/skills/ (a dir
  without SKILL.md is a category), the INDEX.md line updated, new files
  git add -N'd (flake eval must see them tracked), no flat skill dirs.

Git rules for ~/nix-config: the review may commit and push its OWN limited
edits (skill patches, INDEX.md fixes) — stage only what you changed; NEVER run
./rebuild.nu (activation is human-only) and NEVER sudo.

Already captured, or nothing durable → change nothing.

FINAL REPORT: one line per change (file/page + why) — if you changed skills,
close with the reminder that ./rebuild.nu is required to activate them — or
exactly "Self-review did not result in any necessary changes." Nothing else."""

_lock = threading.Lock()
_watermarks: dict[str, dict] = {}
# sid -> {"n": int, "ts": float}: tool failures since the last stamp (popped
# on stamp). Persisted — friction is not re-derivable from history and a
# gateway restart must not wipe it.
_failures: dict[str, dict] = {}
# sid -> {"n": int, "ts": float}: peak assistant turns seen (monotonic). Drives
# the BYPASS_ASSISTANT_TURNS gate; monotonic + persisted so a compaction that
# shrinks the history cannot un-trip it.
_turn_counts: dict[str, dict] = {}
# sid -> {"state": "pending"|"nudged", "ts": float}; NOT persisted — a restart
# drops queued nudges (the watermark file keeps the cadence). "pending": the
# gate fired, the nudge has not ridden a turn yet. "nudged": delivered via
# pre_llm_call; the next post_llm_call is the capture turn and stamps.
_phases: dict[str, dict] = {}


def _watermark_file() -> Path:
    home = os.environ.get("HERMES_HOME", "").strip() or str(Path.home() / ".hermes")
    return Path(home) / "self-review-watermarks.json"


def _load() -> None:
    global _watermarks, _failures, _turn_counts
    _watermarks, _failures, _turn_counts = {}, {}, {}
    try:
        raw = json.loads(_watermark_file().read_text())
        if not isinstance(raw, dict):
            return
        if raw.get("version") in (2, 3):
            # v2 and v3 share the shape; v2 watermarks lack noChangeStreak
            # (defaulted via .get at the read sites).
            w, f, t = raw.get("watermarks"), raw.get("failures"), raw.get("turn_counts")
            if isinstance(w, dict):
                _watermarks = {k: v for k, v in w.items() if isinstance(v, dict)}
            if isinstance(f, dict):
                _failures = {k: v for k, v in f.items() if isinstance(v, dict)}
            if isinstance(t, dict):
                _turn_counts = {k: v for k, v in t.items() if isinstance(v, dict)}
        else:
            # legacy: the top-level mapping IS the watermark map
            _watermarks = {k: v for k, v in raw.items() if isinstance(v, dict)}
    except Exception:
        _watermarks, _failures, _turn_counts = {}, {}, {}  # missing/corrupt file = no history


def _prune_stale(d: dict, now: float) -> None:
    """Drop entries older than WATERMARK_MAX_AGE_S, then cap at
    MAX_TRACKED_SESSIONS by ts (caller holds _lock)."""
    for key in [k for k, v in d.items() if not isinstance(v, dict) or now - v.get("ts", 0) > WATERMARK_MAX_AGE_S]:
        del d[key]
    if len(d) > MAX_TRACKED_SESSIONS:
        excess = sorted(d, key=lambda k: d[k].get("ts", 0))[: len(d) - MAX_TRACKED_SESSIONS]
        for key in excess:
            del d[key]


def _save() -> None:
    """Persist watermark + failure + turn-counter state (caller holds _lock).
    Best-effort: a failed write only loses cadence/friction memory."""
    now = time.time()
    _prune_stale(_watermarks, now)
    _prune_stale(_failures, now)
    _prune_stale(_turn_counts, now)
    try:
        path = _watermark_file()
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".tmp")
        payload = {
            "version": 3,
            "watermarks": _watermarks,
            "failures": _failures,
            "turn_counts": _turn_counts,
        }
        tmp.write_text(json.dumps(payload, indent=1) + "\n")
        tmp.replace(path)
    except Exception:
        logger.debug("self-review: state write failed", exc_info=True)


def _text_of(content) -> str:
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return " ".join(
            str(b.get("text", "")) for b in content if isinstance(b, dict)
        )
    return ""


def _bump_turns(sid: str, assistant_turns: int) -> None:
    """Record the session's peak assistant turns (monotonic; caller holds _lock)."""
    cur = _turn_counts.get(sid)
    peak = assistant_turns if not cur else max(assistant_turns, cur.get("n", 0))
    if not cur or peak != cur.get("n"):
        _turn_counts[sid] = {"n": peak, "ts": time.time()}


def _on_pre_llm_call(**kw) -> dict | None:
    """Deliver a queued nudge as turn context (one-shot)."""
    try:
        sid = kw.get("session_id") or ""
        with _lock:
            phase = _phases.get(sid)
            if not phase or phase["state"] != "pending":
                return None
            if time.time() - phase["ts"] > NUDGE_TTL_S:
                del _phases[sid]
                logger.info("self-review: nudge for sid=%s expired unanswered", sid)
                return None
            phase["state"] = "nudged"  # one-shot: the capture turn follows
            phase["ts"] = time.time()  # fresh TTL from delivery, not gate time
        logger.info("self-review: nudge delivered via pre_llm_call sid=%s", sid)
        return {"context": NUDGE}
    except Exception:
        logger.debug("self-review: pre_llm_call nudge failed", exc_info=True)
        return None


def _on_post_tool_call(**kw) -> None:
    try:
        status = kw.get("status")
        if status not in (None, "ok"):
            sid = kw.get("session_id") or ""
            if sid:
                with _lock:
                    cur = _failures.get(sid)
                    _failures[sid] = {
                        "n": (cur.get("n", 0) if cur else 0) + 1,
                        "ts": time.time(),
                    }
                    _save()  # persist at once: friction is not re-derivable
    except Exception:
        logger.debug("self-review: post_tool_call gate failed", exc_info=True)


def _on_post_compaction(**kw) -> None:
    try:
        old = kw.get("old_session_id") or ""
        new = kw.get("session_id") or ""
        if old and new and old != new:
            with _lock:
                if old in _watermarks:
                    _watermarks[new] = _watermarks.pop(old)
                if old in _failures:
                    _failures[new] = _failures.pop(old)
                if old in _turn_counts:
                    _turn_counts[new] = _turn_counts.pop(old)
                if old in _phases:
                    _phases[new] = _phases.pop(old)
                _save()
    except Exception:
        logger.debug("self-review: post_compaction remap failed", exc_info=True)


def _on_post_llm_call(**kw) -> None:
    try:
        sid = kw.get("session_id") or ""
        if not sid:
            return
        history = kw.get("conversation_history") or []
        assistant_turns = sum(
            1 for m in history if isinstance(m, dict) and m.get("role") == "assistant"
        )
        user_turns = sum(
            1 for m in history if isinstance(m, dict) and m.get("role") == "user"
        )

        with _lock:
            _bump_turns(sid, assistant_turns)
            phase = _phases.get(sid)
            if phase is not None:
                if time.time() - phase["ts"] > NUDGE_TTL_S:
                    del _phases[sid]
                    logger.info("self-review: nudge for sid=%s expired unanswered", sid)
                    return
                if phase["state"] != "nudged":
                    # Not delivered yet; it rides the next pre_llm_call.
                    return
                # The nudge was delivered on this turn: the reply is the capture
                # pass (or an ignore). Stamp POST-capture — after the review's
                # own turns — so a review never counts toward, or triggers, its
                # own next fire; the mandated no-change report drives the
                # streak (productive or ignored reviews reset it).
                no_change = NO_CHANGE_PHRASE in _text_of(kw.get("assistant_response"))
                prev_streak = (_watermarks.get(sid) or {}).get("noChangeStreak", 0)
                streak = prev_streak + 1 if no_change else 0
                _watermarks[sid] = {
                    "turns": assistant_turns,
                    "msg_len": len(history),
                    "ts": time.time(),
                    "noChangeStreak": streak,
                }
                _failures.pop(sid, None)
                del _phases[sid]
                _save()
                logger.info(
                    "self-review: capture settled sid=%s no_change=%s streak=%d",
                    sid, no_change, streak,
                )
                return

            # Gate: hard turn interval since the last STAMP (first fire: since
            # start); a no-change streak doubles it (capped ×2).
            prev = _watermarks.get(sid)
            if prev is not None:
                interval = MIN_TURNS_BETWEEN_REVIEWS * (
                    2 if prev.get("noChangeStreak", 0) > 0 else 1
                )
                if assistant_turns - prev.get("turns", 0) < interval:
                    return
            elif (
                assistant_turns < MIN_FIRST_ASSISTANT_TURNS
                or user_turns < MIN_USER_MESSAGES
            ):
                return
            # Learning signals, counted only over the window since the last
            # stamp — old friction must not re-trigger a review. The turn
            # bypass is session-wide (peak turns), not window-scoped.
            start = min(prev.get("msg_len", 0) if prev else 0, len(history))
            correction = any(
                isinstance(m, dict)
                and m.get("role") == "user"
                and CORRECTION.search(_text_of(m.get("content")))
                for m in history[start:]
            )
            fcur = _failures.get(sid)
            fails = fcur.get("n", 0) if fcur else 0
            tcur = _turn_counts.get(sid)
            bypass = bool(tcur and tcur.get("n", 0) >= BYPASS_ASSISTANT_TURNS)
            if not (correction or fails >= MIN_FAILED_TOOLS or bypass):
                return
            # Fire: queue the nudge. NO stamp here — the stamp lands when the
            # capture turn settles, so the review's own turns never count
            # toward its own trigger.
            _phases[sid] = {"state": "pending", "ts": time.time()}

        # Delivery is context-only: _on_pre_llm_call rides the nudge on the
        # parent's next turn. Never inject it as a user message — memory hooks
        # record every user turn as a user-prompt observation and session
        # recovery replays those, so plugin control text must not travel as
        # user content (it compounded into a self-propagating nudge loop).
        logger.info("self-review: nudge queued sid=%s; delivered via the next turn's context", sid)
    except Exception:
        # A broken gate must never disturb the session.
        logger.debug("self-review: post_llm_call gate failed", exc_info=True)


def register(ctx) -> None:
    _load()
    ctx.register_hook("pre_llm_call", _on_pre_llm_call)
    ctx.register_hook("post_llm_call", _on_post_llm_call)
    ctx.register_hook("post_tool_call", _on_post_tool_call)
    ctx.register_hook("post_compaction", _on_post_compaction)