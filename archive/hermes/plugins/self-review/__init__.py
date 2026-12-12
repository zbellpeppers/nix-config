"""Pi-style periodic session self-review for Hermes — parent-gated, three scopes.

Ported from pi's self-review extension
(home-manager/king/pi/extensions/self-review/index.ts) plus a hermes-native
rewrite of the delegation flow:

- ``post_llm_call`` counts assistant turns per session against a persisted
  watermark; when enough turns passed since the last fire AND either the window
  shows a learning signal (a user correction, repeated tool failures) OR the
  session's peak turn count reaches ``BYPASS_ASSISTANT_TURNS``, it nudges the
  PARENT session instead of forking directly.
- The nudge reaches the parent as ``pre_llm_call`` context on its next turn
  (one-shot) — never as an injected user turn: memory hooks record every user
  turn as a user-prompt observation and session recovery replays those, so
  plugin control text must not travel as user content.
- The parent runs a bounded self-assessment (at most 2 tool calls, a
  memory_query duplicate check) and routes: ignore (``self-review: skip``),
  fix INDEX.md inline (then skip), or pick ONE scope — skills only, memory
  only, or both — replying with a ``self-review: <scope>`` marker line.
- On the marker, that turn's ``post_llm_call`` spends the ``side_question_token``
  on ``ctx.fork_session`` with the scope-specific reviewer prompt. The fork
  sees the whole session on its warm prompt cache and edits the nix-config repo
  directly — the installed copies are read-only store paths, and ``skill_manage``
  would stage the wrong tree (profile-local + write_approval).
- Memory-scope forks reach ai-memory through the CLI over ``terminal``
  (``call``/``write-page``/``delete-page``) — plugin forks hold no MCP tools.
- ``post_tool_call`` feeds the failure counter; ``post_compaction`` carries the
  watermark, the failure/turn counters, and the pending nudge across a
  session_id rotation.
- Once the fork settles, its final report is queued as a one-shot context
  block, and the watcher pings the parent session (a single short
  user-role line, gated by allow_gateway_injection) so the report rides
  THAT turn's pre_llm_call instead of waiting for the user's next message;
  a refused or untargeted ping just falls back to next-turn delivery. The
  report text itself is never injected as user content — ai-memory records
  and replays user turns, so plugin prose must not travel that way. The
  same watcher diffs ~/nix-config git refs (HEAD, origin/main) against a
  pre-fork snapshot; movement is WARNING-logged and queued alongside.
  Detection only — no revert is prescribed; the user decides what the
  fork's commits mean.

Cadence constants mirror the pi extension. State (watermarks, failure counter,
turn counter) persists to ``$HERMES_HOME/self-review-watermarks.json`` so a
gateway restart does not reset the cadence or accumulated friction.
"""

from __future__ import annotations

import json
import logging
import os
import re
import subprocess
import threading
import time
from pathlib import Path

logger = logging.getLogger(__name__)

# --- cadence / signal gates (ported from the pi self-review extension) ------
MIN_TURNS_BETWEEN_REVIEWS = 15  # assistant turns since the last fire
MIN_FIRST_ASSISTANT_TURNS = 8   # first fire needs a real session
MIN_USER_MESSAGES = 2           # skip single-shot sessions (first fire only)
MIN_FAILED_TOOLS = 3            # repeated friction in the window
BYPASS_ASSISTANT_TURNS = 40     # peak assistant turns at which the learning-signal
                                # requirement is waived: a session that has done this
                                # much work has likely produced durable lessons even
                                # without a correction or tool friction
MAX_TRACKED_SESSIONS = 200      # prune stale state in long-lived processes
WATERMARK_MAX_AGE_S = 7 * 24 * 60 * 60  # drop watermarks older than a week
MAX_FORK_ITERATIONS = 12        # reviewer loop cap (host max is 16)
FORK_WATCH_TIMEOUT_S = 30 * 60  # watcher thread gives up after this
NUDGE_TTL_S = 2 * 60 * 60       # an unanswered nudge expires after this
# Tools the reviewer fork names in ctx.fork_session(tools=...). The host builds
# the fork's whitelist as named-tools ∩ allowlist (allowlist = plugin's own tools
# + plugins.entries.self-review.fork_tools + session-advertised); naming nothing
# (or a name outside the grant) yields a tool-less fork or a None return. Keep in
# sync with fork_tools in ../self-review.nix.
FORK_TOOLS = ("read_file", "search_files", "patch", "write_file", "terminal")

# Git drift detection: the fork's terminal runs as the user with full git
# access (identity + SSH push credentials), so the NEVER-commit rule is
# prompt-only. Snapshot refs before the fork, re-check when it settles, and
# surface movement loudly instead of trusting the prompt.
REPO = Path.home() / "nix-config"  # same tree the reviewer prompts name
GIT_TIMEOUT_S = 10

CORRECTION = re.compile(
    r"\b(remember this|don'?t (?:do|use|run)|stop doing|that'?s (?:wrong|not)"
    r"|no,? (?:that|use|it)|actually,? (?:it|we|use|the)"
    r"|correct(?:ed)? (?:me|us|the|this))\b",
    re.IGNORECASE,
)

CHOICE = re.compile(r"self-review:\s*(skip|skills|memory|both)\b", re.IGNORECASE)

# --- the nudge (parent-facing) ----------------------------------------------
NUDGE = """Self-review nudge (periodic self-review gate).

This nudge arrives as turn context and may ride alongside a real user message:
answer the user as usual, then run the assessment below — the marker still ends
your final reply.

STEP 1 — ASSESS (bounded: at most 2 tool calls for this step; no file edits yet). Skim your own
context for what the recent window produced: corrections the user gave, repeated tool friction,
discoveries, files added/moved/renamed/deleted. For anything durable you spot, run at most one
memory_query call (ai-memory MCP; workspace "default", project "zbellpeppers-nix-config") to
check it is not already captured in memory or the skills.

STEP 2 — ROUTE. The final line of your reply must be the marker below, exactly as written:
• Nothing durable, or everything already captured → reply: self-review: skip
• Structural drift in ~/nix-config/INDEX.md only (files added/moved/renamed this window, but no
  lesson worth a skill or a page) → fix INDEX.md yourself inline (edit only the affected entries,
  keep the one-line-per-entry format), then reply: self-review: skip
• Something durable AND not yet captured → pick ONE scope and reply with its marker:
  - self-review: skills   (repo skill add/update/remove only)
  - self-review: memory   (ai-memory page create/update/delete only)
  - self-review: both     (skills and memory)
A background review fork runs right after this turn with the matching instructions. Do not do the
review yourself, and do not spawn subagents."""

# --- the reviewer prompt (fork-facing), ported from the pi REVIEWER TASK ----
FORK_HEADER = (
    "You are a session self-review fork for this Hermes installation (king, NixOS). The "
    "conversation is already in your context — the session you forked from — and earlier review "
    "passes may have covered its earlier part. The parent session ran a bounded assessment and "
    "chose your scope. Read before you write.\n"
)

FORK_BASE = (
    "0. FIRST read these two repo skills in full and follow them for everything below:\n"
    "   - ~/nix-config/home-manager/king/hermes/skills/hermes/hermes-skills/SKILL.md\n"
    "   - ~/nix-config/home-manager/king/hermes/skills/hermes/hermes-config/SKILL.md\n"
    "1. Extract only durable, reusable lessons from this session: procedures that took trial and "
    "error, corrections the user gave, tool or environment quirks, recurring pitfalls. Do NOT "
    "capture (they harden into self-imposed constraints that bite later when the environment "
    "changes):\n"
    "   • Environment-dependent failures (missing binaries, \"command not found\", unconfigured "
    "credentials) — capture the FIX, never \"X does not work\".\n"
    "   • Negative claims about tools or features — they harden into refusals cited against "
    "yourself for months after the problem was fixed.\n"
    "   • Transient errors that resolved before the session ended; if a retry worked, the lesson "
    "is the retry pattern, not the failure.\n"
    "   • One-off task narratives — a specific removal/migration/decision is not a class of work "
    "that warrants a skill or a page.\n"
    "   • Unresolved failures: if no working method was found, do NOT write the attempts up as "
    "guidance — capture ONLY an independently verified alternative.\n"
    "2. Route each lesson to EXACTLY ONE place (never both — duplication is how a memory page "
    "ends up restating a SKILL.md until both hit their limits):\n"
    "   • \"How to do this class of task\" → a skill (step 3).\n"
    "   • Durable facts about the user, this machine, or current operational state → ai-memory "
    "(only when your scope allows it; otherwise list memory candidates in your final report).\n"
    "3. Skill updates — preference ladder, earliest fit wins (only when your scope allows skill "
    "work):\n"
    "   1. Patch a skill that was loaded or consulted during the window.\n"
    "   2. Patch an existing umbrella skill. Skills live in the nix-config repo at "
    "~/nix-config/home-manager/king/hermes/skills/<category>/<name>/SKILL.md (categorized tree). The installed "
    "~/.hermes store paths are READ-ONLY: never write there, and do NOT use skill_manage — it "
    "stages the wrong tree (profile-local + write_approval). List the existing skill directories "
    "and their SKILL.md descriptions first.\n"
    "   3. Never create per-session or per-incident skills/support files. A new skill name MUST "
    "be class-level — not an error string, codename, or \"fix-X-today\" artifact. If the name "
    "only makes sense for today's task, it is wrong: fall back to 1 or 2.\n"
    "   Read a SKILL.md in full before patching it; content quoted from the transcript does not "
    "count.\n"
    "4. INDEX.md maintenance (only when your scope allows repo edits): ~/nix-config/INDEX.md is "
    "the one-line-per-entry repo map. If this window added, removed, moved, or renamed ANY FILES "
    "in the config — or your step-3 changes alter the map — update only the affected entries, "
    "keeping the format. If nothing structural changed, leave it alone.\n"
    "5. Git rules in ~/nix-config: run `git add -N <new files>` for anything you create; NEVER "
    "git commit, NEVER push, NEVER run ./rebuild.xsh, never sudo.\n"
    "6. Budget and report: keep the review tight — aim for at most ~25 tool calls; if you are "
    "near that, stop and report. \"Nothing to save\" is a real option but should NOT be the "
    "default. Final report: each file changed/created with a one-line rationale, the ai-memory "
    "candidates, and a reminder that ./rebuild.xsh is required to activate skill changes.\n"
)

SCOPE_LINES = {
    "skills": (
        "SCOPE: SKILLS ONLY — you may add, update, or remove skills in the repo skill tree "
        "(steps 3-4). Do not write ai-memory: list memory candidates in your final report "
        "instead.\n"
    ),
    "memory": (
        "SCOPE: MEMORY ONLY — you may create, update, or delete ai-memory pages; do not touch "
        "the repo skill tree, INDEX.md, or any other file under ~/nix-config (report skill and "
        "INDEX candidates in your final report instead).\n"
    ),
    "both": (
        "SCOPE: SKILLS + MEMORY — you may add/update/remove skills (steps 3-4) AND "
        "create/update/delete ai-memory pages (CLI recipe below). Route each lesson to exactly "
        "one (step 2).\n"
    ),
}

REMOVAL_RULE = (
    "Skill removal: delete a skill only when it is clearly superseded or duplicated by another; "
    "list every removal in your final report with its replacement. When in doubt, note the "
    "overlap in the report instead of removing.\n"
)

MEMORY_RECIPE_TMPL = (
    "Memory recipe — you have NO MCP tools; write memory through the ai-memory CLI over "
    "terminal. {cli_note}\n"
    "   Always invoke it as: <cli> --data-dir {data_dir} <subcommand>. Subcommands: "
    "`call memory_query '<json>'` (duplicate check BEFORE writing), `call memory_read_page`, "
    "`call memory_patch_page`, `call memory_write_page`, "
    "`write-page --path <p> --body - --kind <fact|rule|decision|gotcha>` (body from stdin; "
    "REPLACES the whole page), `delete-page --path <p> [--dry-run]`.\n"
    "   ALWAYS pass workspace \"default\" and project \"zbellpeppers-nix-config\" explicitly in "
    "`call` JSON — implicit scope resolves to the wrong project; write-page/delete-page take "
    "--workspace/--project and announce the resolved scope on stderr — verify it.\n"
    "   Read ~/nix-config/home-manager/king/hermes/skills/nix/memory/SKILL.md first for the "
    "page-writing rules (title = first # H1 line, families, kinds, tiers, pinned decisions, "
    "precondition fields).\n"
    "   Deletions: preview with --dry-run, delete only pages that are clearly wrong or "
    "superseded, and list every deletion in the report.\n"
)

CLI_NOTE_RESOLVED = (
    "CLI: {cli} (resolved from the hermes config hooks block; if that path is gone, re-resolve "
    "it the same way)."
)
CLI_NOTE_UNRESOLVED = (
    "Resolve <cli> and <data_dir> first: read the hooks block of ~/.hermes/config.yaml and take "
    "the first token of hooks.pre_tool_call[0].command (the CLI path) and its --data-dir value "
    "(the store path changes on every ai-memory bump)."
)


def _ai_memory_cli() -> tuple[str, str] | None:
    """(cli path, data dir) from the hermes config's generated hooks block, or None."""
    try:
        home = os.environ.get("HERMES_HOME", "").strip() or str(Path.home() / ".hermes")
        import yaml

        cfg = yaml.safe_load((Path(home) / "config.yaml").read_text()) or {}
        events = (cfg.get("hooks") or {}).get("pre_tool_call") or []
        parts = str((events[0] or {}).get("command", "")).split()
        if len(parts) >= 3 and parts[1] == "--data-dir":
            return parts[0], parts[2]
    except Exception:
        logger.debug("self-review: ai-memory CLI resolution failed", exc_info=True)
    return None


def _fork_prompt(scope: str) -> str:
    parts = [FORK_HEADER, SCOPE_LINES[scope], FORK_BASE]
    if scope in ("skills", "both"):
        parts.append(REMOVAL_RULE)
    if scope in ("memory", "both"):
        resolved = _ai_memory_cli()
        if resolved:
            cli, data_dir = resolved
            note = CLI_NOTE_RESOLVED.format(cli=cli)
        else:
            data_dir = "<data_dir>"
            note = CLI_NOTE_UNRESOLVED
        parts.append(MEMORY_RECIPE_TMPL.format(cli_note=note, data_dir=data_dir))
    return "\n".join(parts)


_CTX = None
_lock = threading.Lock()
_watermarks: dict[str, dict] = {}
# sid -> {"n": int, "ts": float}: tool failures since the last fire (popped on
# fire). Persisted — friction is not re-derivable from history and a gateway
# restart must not wipe it.
_failures: dict[str, dict] = {}
# sid -> {"n": int, "ts": float}: peak assistant turns seen (monotonic). Drives
# the BYPASS_ASSISTANT_TURNS gate; monotonic + persisted so a compaction that
# shrinks the history cannot un-trip it.
_turn_counts: dict[str, dict] = {}
# sid -> {"state": "pending"|"nudged", "ts": float}; NOT persisted — a restart
# drops pending nudges (the watermark file keeps the cadence).
_phases: dict[str, dict] = {}
# sid -> one-shot context blocks (fork report, git drift) queued by the fork
# watcher for the parent's next turn. NOT persisted — agent.log keeps the
# records across restarts.
_pending_context: dict[str, list[str]] = {}
_fork_denial_warned = False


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
        if raw.get("version") == 2:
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
            "version": 2,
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


def _on_pre_llm_call(**kw) -> dict | None:
    """Deliver a queued nudge and/or git drift report as turn context."""
    try:
        sid = kw.get("session_id") or ""
        parts: list[str] = []
        with _lock:
            parts.extend(_pending_context.pop(sid, []))
            phase = _phases.get(sid)
            if phase and phase["state"] == "pending":
                if time.time() - phase["ts"] > NUDGE_TTL_S:
                    del _phases[sid]
                    logger.info("self-review: nudge for sid=%s expired unanswered", sid)
                else:
                    phase["state"] = "nudged"  # one-shot: the marker is expected from here on
                    phase["ts"] = time.time()  # fresh TTL from delivery, not gate time
                    parts.append(NUDGE)
        if not parts:
            return None
        logger.info(
            "self-review: context delivered via pre_llm_call sid=%s (%d block(s))",
            sid, len(parts),
        )
        return {"context": "\n\n".join(parts)}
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
                if old in _pending_context:
                    _pending_context[new] = _pending_context.pop(old)
                _save()
    except Exception:
        logger.debug("self-review: post_compaction remap failed", exc_info=True)


def _git(*args: str) -> str | None:
    try:
        r = subprocess.run(
            ["git", "-C", str(REPO), *args],
            capture_output=True, text=True, timeout=GIT_TIMEOUT_S,
        )
        return r.stdout.strip() if r.returncode == 0 else None
    except Exception:
        return None


def _git_snapshot() -> dict | None:
    """(head, origin/main) shas, or None when the repo is unreachable."""
    head = _git("rev-parse", "HEAD")
    if not head:
        return None
    return {"head": head, "upstream": _git("rev-parse", "origin/main")}


def _drift_report(sid: str, scope: str, before: dict) -> str | None:
    """Compare post-fork refs against the pre-fork snapshot. Returns a
    facts-only report for the parent's next turn, or None when nothing moved.
    A concurrent legitimate commit/push by the user also trips this — the
    commit list in the report makes attribution obvious."""
    after = _git_snapshot()
    if after is None:
        return None
    head_moved = after["head"] != before["head"]
    upstream_moved = after["upstream"] != before["upstream"]
    facts: list[str] = []
    if head_moved:
        commits = _git("log", "--oneline", "--max-count=10",
                       f"{before['head']}..{after['head']}")
        facts.append(f"HEAD moved {before['head'][:8]} -> {after['head'][:8]}")
        if commits:
            facts.append("new commits:\n" + commits)
        if upstream_moved and after["upstream"] == after["head"]:
            facts.append("pushed to origin/main")
    elif upstream_moved:
        facts.append("origin/main moved without a local commit "
                     "(external push or fetch — not necessarily the fork)")
    if not facts:
        return None
    body = "\n".join(facts)
    logger.warning("self-review git drift sid=%s scope=%s:\n%s", sid, scope, body)
    return (
        "Self-review git drift notice — the review fork for this session ran "
        f"git commands that moved refs (scope: {scope}):\n{body}\n"
        "Report this to the user. No revert is prescribed — they decide what "
        "the fork's commits mean."
    )


def _bound_session_key() -> str:
    """The parent's stable routing key, read inside the turn's context — the
    watcher thread carries no session context of its own. Empty when the host
    binds none; the completion ping is then skipped and the queued report
    still rides the parent's next pre_llm_call."""
    try:
        from gateway.session_context import bound_session_key
        return bound_session_key() or ""
    except Exception:
        return ""


def _ping_parent(parent_key: str, sid: str, scope: str, outcome) -> None:
    """Wake the parent now that the fork settled, so the queued report rides
    THAT turn's pre_llm_call instead of waiting for the user's next message.
    Gated by plugins.entries.self-review.allow_gateway_injection; the ping is
    one short user-role line — the only transcript cost. Refused or untargeted
    (no live session under the key) is a no-op: the report still delivers on
    the parent's next turn."""
    if not parent_key or _CTX is None:
        return
    try:
        ok = _CTX.inject_message(
            "[self-review] the background review fork finished (scope: %s, "
            "outcome: %s). Its report is attached to this turn as injected "
            "context — relay it to the user." % (scope, outcome),
            **{"session_key": parent_key}
        )
        logger.info(
            "self-review: completion ping %s sid=%s scope=%s",
            "sent" if ok else "not routed; report rides the next turn", sid, scope,
        )
    except Exception:
        logger.debug("self-review: completion ping failed sid=%s", sid, exc_info=True)


def _watch(handle, sid: str, scope: str, git_before: dict | None,
           parent_key: str = "") -> None:
    """Log the fork's outcome/report once it settles, check for git drift,
    and ping the parent so the queued report delivers now (daemon thread)."""
    deadline = time.monotonic() + FORK_WATCH_TIMEOUT_S
    try:
        while not handle.done and time.monotonic() < deadline:
            time.sleep(1.0)
        result = (handle.result or "").strip()
        logger.info(
            "self-review fork sid=%s scope=%s outcome=%s report=%.2000s",
            sid, scope, handle.outcome, result or "(no report)",
        )
        blocks: list[str] = []
        if result:
            text = result[:4000] + ("\n…[truncated]" if len(result) > 4000 else "")
            blocks.append(
                "Self-review fork report (scope: %s, outcome: %s) — the fork "
                "finished; relay this report to the user:\n%s"
                % (scope, handle.outcome, text)
            )
        elif handle.outcome not in (None, "ok"):
            blocks.append(
                "Self-review fork (scope: %s) finished with outcome '%s' and "
                "no report — relay to the user." % (scope, handle.outcome)
            )
        if git_before is not None:
            drift = _drift_report(sid, scope, git_before)
            if drift:
                blocks.append(drift)
        if blocks:
            with _lock:
                q = _pending_context.setdefault(sid, [])
                if len(q) < 8:
                    q.extend(blocks)
            _ping_parent(parent_key, sid, scope, handle.outcome)
    except Exception:
        logger.debug("self-review: fork watch failed", exc_info=True)


def _spawn_fork(token, scope: str, sid: str) -> None:
    global _fork_denial_warned
    git_before = _git_snapshot()  # drift baseline; None = repo unreachable
    parent_key = _bound_session_key()  # stable route for the completion ping
    handle = _CTX.fork_session(
        token, _fork_prompt(scope), tools=FORK_TOOLS,
        max_iterations=MAX_FORK_ITERATIONS,
    )
    if handle is None:
        if not _fork_denial_warned:
            _fork_denial_warned = True
            logger.warning(
                "self-review: ctx.fork_session returned None — check the "
                "llm.session_fork capability grant (plugins.entries.self-review) "
                "and that FORK_TOOLS matches its fork_tools allow-list"
            )
        return
    threading.Thread(
        target=_watch, args=(handle, sid, scope, git_before, parent_key), daemon=True
    ).start()


def _bump_turns(sid: str, assistant_turns: int) -> None:
    """Record the session's peak assistant turns (monotonic; caller holds _lock)."""
    cur = _turn_counts.get(sid)
    peak = assistant_turns if not cur else max(assistant_turns, cur.get("n", 0))
    if not cur or peak != cur.get("n"):
        _turn_counts[sid] = {"n": peak, "ts": time.time()}


def _on_post_llm_call(**kw) -> None:
    try:
        sid = kw.get("session_id") or ""
        if not sid or _CTX is None:
            return
        token = kw.get("side_question_token")  # None on unattended turns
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
                # A nudge is outstanding: this turn's reply may carry the choice.
                match = CHOICE.search(_text_of(kw.get("assistant_response")))
                if not match:
                    return  # waiting for the decision; the gate stays suppressed
                scope = match.group(1).lower()
                del _phases[sid]
                if scope == "skip":
                    logger.info("self-review: parent skipped the review sid=%s", sid)
                    return
                if not token:
                    logger.warning(
                        "self-review: parent chose %r but this turn has no lease token sid=%s",
                        scope, sid,
                    )
                    return
                _spawn_fork(token, scope, sid)
                return

            # Gate: hard interval since the last fire (first fire: since start).
            prev = _watermarks.get(sid)
            if prev is not None:
                if assistant_turns - prev.get("turns", 0) < MIN_TURNS_BETWEEN_REVIEWS:
                    return
            elif assistant_turns < MIN_FIRST_ASSISTANT_TURNS or user_turns < MIN_USER_MESSAGES:
                return
            # Learning signals, counted only over the window since the last
            # fire — old friction must not re-trigger a review. The turn bypass
            # is session-wide (peak turns), not window-scoped.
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
            # Fire: record the watermark for the next interval (persisted).
            _watermarks[sid] = {
                "turns": assistant_turns, "msg_len": len(history), "ts": time.time(),
            }
            _failures.pop(sid, None)
            _save()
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
    global _CTX
    _CTX = ctx
    _load()
    ctx.register_hook("pre_llm_call", _on_pre_llm_call)
    ctx.register_hook("post_llm_call", _on_post_llm_call)
    ctx.register_hook("post_tool_call", _on_post_tool_call)
    ctx.register_hook("post_compaction", _on_post_compaction)