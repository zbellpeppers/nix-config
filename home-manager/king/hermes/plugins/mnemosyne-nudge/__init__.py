"""Mnemosyne memory nudge.

The built-in background memory review (``memory.nudge_interval``) only fires
when the built-in MEMORY.md/USER.md store is enabled (``agent._memory_store``
is non-None). This deployment runs ``memory.provider = mnemosyne`` with the
built-in store deliberately off (so the model does not split between two
stores), so that review never fires and nothing periodically prompts the
agent to save to Mnemosyne.

This plugin re-creates the same cadence as a ``pre_llm_call`` context
injection: every N user turns (the same ``memory.nudge_interval`` value) a
short note is appended to the turn's user message, nudging the main agent —
which already carries the ``mnemosyne_*`` tools — to consider saving
durable information. No forks, no capabilities, no consent flow.
"""

import logging

logger = logging.getLogger(__name__)

DEFAULT_INTERVAL = 10
_MAX_TRACKED_SESSIONS = 512

# Per-session state: [turns_since_nudge, last_seen_turn_id].
_state = {}
_interval = None

_NUDGE = (
    "[Memory nudge] Review this session so far and, if anything durable "
    "emerged, save it to Mnemosyne memory now: mnemosyne_remember for facts, "
    "preferences, and insights (scope=global for user-level ones), "
    "mnemosyne_remember_canonical for stable identity/profile slots, and "
    "mnemosyne_triple_add for subject-predicate-object relationships. Skip "
    "one-off task progress, transient errors that resolved, and anything "
    "already stored. If nothing is worth saving, just continue."
)


def register(ctx):
    """Register the pre-LLM nudge, only when Mnemosyne is the live provider."""
    global _interval
    _interval = DEFAULT_INTERVAL
    try:
        from hermes_cli.config import load_config

        mem_cfg = (load_config() or {}).get("memory", {})
        if mem_cfg.get("provider", "") != "mnemosyne":
            logger.info(
                "mnemosyne-nudge: memory.provider is %r, not mnemosyne; not registering",
                mem_cfg.get("provider", ""),
            )
            return
        _interval = int(mem_cfg.get("nudge_interval", DEFAULT_INTERVAL))
    except Exception:
        logger.warning("mnemosyne-nudge: config read failed; using default interval",
                       exc_info=True)
        return
    if _interval > 0:
        ctx.register_hook("pre_llm_call", _pre_llm_call)


def _pre_llm_call(session_id=None, turn_id=None, parent_session_id=None, **_kwargs):
    """Tick the per-session turn counter; inject the nudge when the interval is due.

    ``pre_llm_call`` fires on every LLM call, including the tool-loop
    iterations inside one user turn, so the counter advances only when a
    new ``turn_id`` is seen. Delegated children (``parent_session_id`` set)
    are skipped — the nudge is for the main conversation.
    """
    try:
        if not session_id or not turn_id or parent_session_id:
            return None
        if _interval is None or _interval <= 0:
            return None

        st = _state.get(session_id)
        if st is None or st[1] != turn_id:
            # New user turn: advance (first turn of a session counts as 1).
            st = [1, turn_id] if st is None else [st[0] + 1, turn_id]
            _state[session_id] = st
            if len(_state) > _MAX_TRACKED_SESSIONS:
                # Plain dict: first-inserted entries evict first. Good enough
                # for a soft cap; worst case a nudge is late by one cycle.
                _state.pop(next(iter(_state)))
        if st[0] >= _interval:
            st[0] = 0
            return {"context": _NUDGE}
        return None
    except Exception:
        logger.debug("mnemosyne-nudge: hook failed; skipping", exc_info=True)
        return None
