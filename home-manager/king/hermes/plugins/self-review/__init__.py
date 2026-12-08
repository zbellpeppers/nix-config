"""Pi-style periodic session self-review for Hermes.

Replaces the built-in ``auxiliary.background_review`` fork (which this box
disables in nix-config) with a signal-gated reviewer, ported from pi's
self-review extension (archive/pi/home-manager/king/pi/self-review/index.ts):

- ``post_llm_call`` counts user turns per session against a persisted
  watermark; when enough turns passed since the last review AND the window
  shows learning signals (a user correction, or repeated tool failures), it
  spends the turn's ``side_question_token`` on ``ctx.fork_session`` with a
  reviewer prompt.
- The fork sees the whole session on its warm prompt cache and edits the
  nix-config repo's hermes skills directly — the installed copies are
  read-only store paths, and ``skill_manage`` would stage the wrong tree
  (profile-local + write_approval).
- ``post_tool_call`` feeds the failure counter; ``post_compaction`` carries
  the watermark across a session_id rotation.

Cadence constants mirror the pi extension. State (watermarks) persists to
``$HERMES_HOME/self-review-watermarks.json`` so a gateway restart does not
reset the cadence.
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
MIN_TURNS_BETWEEN_REVIEWS = 8   # user turns since the last fire
MIN_FIRST_USER_TURNS = 4        # first fire needs a real session
MIN_FAILED_TOOLS = 3            # repeated friction in the window
MAX_TRACKED_SESSIONS = 200      # prune stale state in long-lived processes
WATERMARK_MAX_AGE_S = 7 * 24 * 60 * 60  # drop watermarks older than a week
MAX_FORK_ITERATIONS = 12        # reviewer loop cap (host max is 16)
FORK_WATCH_TIMEOUT_S = 30 * 60  # watcher thread gives up after this

CORRECTION = re.compile(
    r"\b(remember this|don'?t (?:do|use|run)|stop doing|that'?s (?:wrong|not)"
    r"|no,? (?:that|use|it)|actually,? (?:it|we|use|the)"
    r"|correct(?:ed)? (?:me|us|the|this))\b",
    re.IGNORECASE,
)

REVIEW_PROMPT = (
    "You are a session self-review fork for this Hermes installation (king, NixOS). "
    "The conversation is already in your context — the session you forked from — and "
    "earlier review passes may have covered its earlier part. Extract only lessons "
    "NOT already captured by the skills; read before you write.\n"
    "\n"
    "0. FIRST read these two repo skills in full and follow them for everything below:\n"
    "   - ~/nix-config/home-manager/king/hermes/skills/hermes-skills/SKILL.md\n"
    "   - ~/nix-config/home-manager/king/hermes/skills/hermes-config/SKILL.md\n"
    "1. Extract only durable, reusable lessons from this session: procedures that took "
    "trial and error, corrections the user gave, tool or environment quirks, recurring "
    "pitfalls. Skip one-off task details, code snippets, and session outcomes. A smooth "
    "session with nothing new: change nothing and say so.\n"
    "2. Skills live in the nix-config repo at "
    "~/nix-config/home-manager/king/hermes/skills/<name>/SKILL.md (flat tree).\n"
    "   - Installed copies (~/.hermes store paths) are READ-ONLY: never write there, and "
    "do NOT use skill_manage — edit the repo copies directly.\n"
    "   - List the existing skill directories and their SKILL.md descriptions first.\n"
    "   - Prefer patching an existing skill. Create a new skill only when nothing "
    "existing covers the pattern AND it is clearly reusable across sessions.\n"
    "   - New skills: directory + SKILL.md with frontmatter name + description; the "
    "description carries the trigger signals.\n"
    "3. INDEX.md maintenance: ~/nix-config/INDEX.md is the one-line-per-entry repo map. "
    "If this session added, removed, moved, or renamed files under hosts/, "
    "home-manager/, modules/, overlays/, or desktop-envs/ — or your step-2 changes alter "
    "the map — update the affected entries only, keeping the format. If nothing "
    "structural changed, leave it alone.\n"
    "4. Durable decisions/rules/gotchas that belong in ai-memory rather than a skill: "
    "this fork cannot write memory — list them as suggested memory pages in your final "
    "report instead.\n"
    "5. Git rules in ~/nix-config: run `git add -N <new files>` for anything you create; "
    "NEVER git commit, NEVER push, NEVER run ./rebuild.sh, never sudo.\n"
    "6. Final report: each file changed/created with a one-line rationale, the ai-memory "
    "candidates, and a reminder that `./rebuild.sh` is required to activate skill changes."
)

_CTX = None
_lock = threading.Lock()
_watermarks: dict[str, dict] = {}
_failures: dict[str, int] = {}
_fork_denial_warned = False


def _watermark_file() -> Path:
    home = os.environ.get("HERMES_HOME", "").strip() or str(Path.home() / ".hermes")
    return Path(home) / "self-review-watermarks.json"


def _load() -> None:
    global _watermarks
    try:
        raw = json.loads(_watermark_file().read_text())
        if isinstance(raw, dict):
            _watermarks = {k: v for k, v in raw.items() if isinstance(v, dict)}
    except Exception:
        _watermarks = {}  # missing/corrupt file = no history


def _save() -> None:
    """Persist watermarks (caller holds _lock). Best-effort: a failed write
    only loses cadence memory."""
    now = time.time()
    for key in [k for k, v in _watermarks.items() if now - v.get("ts", 0) > WATERMARK_MAX_AGE_S]:
        del _watermarks[key]
    if len(_watermarks) > MAX_TRACKED_SESSIONS:
        for key in sorted(_watermarks, key=lambda k: _watermarks[k].get("ts", 0))[: len(_watermarks) - MAX_TRACKED_SESSIONS]:
            del _watermarks[key]
    try:
        path = _watermark_file()
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".tmp")
        tmp.write_text(json.dumps(_watermarks, indent=1) + "\n")
        tmp.replace(path)
    except Exception:
        logger.debug("self-review: watermark write failed", exc_info=True)


def _text_of(content) -> str:
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return " ".join(
            str(b.get("text", "")) for b in content if isinstance(b, dict)
        )
    return ""


def _on_post_tool_call(**kw) -> None:
    try:
        status = kw.get("status")
        if status not in (None, "ok"):
            sid = kw.get("session_id") or ""
            if sid:
                with _lock:
                    _failures[sid] = _failures.get(sid, 0) + 1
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
                _save()
    except Exception:
        logger.debug("self-review: post_compaction remap failed", exc_info=True)


def _watch(handle, sid: str) -> None:
    """Log the fork's outcome/report once it settles (daemon thread)."""
    deadline = time.monotonic() + FORK_WATCH_TIMEOUT_S
    try:
        while not handle.done and time.monotonic() < deadline:
            time.sleep(1.0)
        result = (handle.result or "").strip()
        logger.info(
            "self-review fork sid=%s outcome=%s report=%.2000s",
            sid, handle.outcome, result or "(no report)",
        )
    except Exception:
        logger.debug("self-review: fork watch failed", exc_info=True)


def _on_post_llm_call(**kw) -> None:
    try:
        # Unattended turns (cron, subagents, forks) get no lease token.
        token = kw.get("side_question_token")
        sid = kw.get("session_id") or ""
        if not token or not sid or _CTX is None:
            return
        history = kw.get("conversation_history") or []
        user_turns = sum(
            1 for m in history if isinstance(m, dict) and m.get("role") == "user"
        )
        with _lock:
            prev = _watermarks.get(sid)
            # Hard interval since the last fire (first fire: since start).
            if prev is not None:
                if user_turns - prev.get("turns", 0) < MIN_TURNS_BETWEEN_REVIEWS:
                    return
            elif user_turns < MIN_FIRST_USER_TURNS:
                return
            # Learning signals, counted only over the window since the last
            # fire — old friction must not re-trigger a review.
            start = min(prev.get("msg_len", 0) if prev else 0, len(history))
            correction = any(
                isinstance(m, dict)
                and m.get("role") == "user"
                and CORRECTION.search(_text_of(m.get("content")))
                for m in history[start:]
            )
            fails = _failures.get(sid, 0)
            if not (correction or fails >= MIN_FAILED_TOOLS):
                return
            # Fire: record the watermark for the next interval (persisted).
            _watermarks[sid] = {"turns": user_turns, "msg_len": len(history), "ts": time.time()}
            _failures.pop(sid, None)
            _save()

        handle = _CTX.fork_session(token, REVIEW_PROMPT, max_iterations=MAX_FORK_ITERATIONS)
        if handle is None:
            global _fork_denial_warned
            if not _fork_denial_warned:
                _fork_denial_warned = True
                logger.warning(
                    "self-review: ctx.fork_session returned None — check the "
                    "llm.session_fork capability grant (plugins.entries.self-review)"
                )
            return
        threading.Thread(target=_watch, args=(handle, sid), daemon=True).start()
    except Exception:
        # A broken gate must never disturb the session.
        logger.debug("self-review: post_llm_call gate failed", exc_info=True)


def register(ctx) -> None:
    global _CTX
    _CTX = ctx
    _load()
    ctx.register_hook("post_llm_call", _on_post_llm_call)
    ctx.register_hook("post_tool_call", _on_post_tool_call)
    ctx.register_hook("post_compaction", _on_post_compaction)