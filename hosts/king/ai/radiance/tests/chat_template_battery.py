#!/usr/bin/env python3
"""Chat-template battery for the radiance fleet (king).

Throws a fixed probe set at the live /v1/chat/completions (default model
`qwen`), records MASKED responses, runs automated sanity checks, and emits:

  <outdir>/responses.jsonl   one masked record per probe (machine-readable)
  <outdir>/transcript.md     human-readable masked transcript
  stdout                     summary table

Masking is the safety contract: special-token delimiters are rewritten to
<<NAME>> before anything reaches disk or stdout. Raw special tokens and
think markers are radioactive to agent sessions — never cat unmasked server
output into one (they strip or terminate generation). Scans run on raw text;
only counts/codepoints are recorded.

Stdlib only. Reads the API key from /run/agenix/radiance_api_key (never
printed). See README.md in this directory.

Usage: python3 chat_template_battery.py [--model qwen]
         [--base-url http://127.0.0.1:8000] [--outdir DIR]
"""

import argparse
import json
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

ZWSP = chr(0x200B)
TOKEN_RE = re.compile("<" + ZWSP + "?\\|([^<>|]*)\\|>")
LEAK_RE = re.compile("<" + ZWSP + "?\\||\\|>")
INVISIBLE_EXTRA = ZWSP + "\u200c\u200d\u2060\ufeff"  # ZWSP ZWNJ ZWJ word-joiner BOM


def mask(s):
    """Rewrite special-token delimiters; names inside stay (safe ASCII)."""
    s = TOKEN_RE.sub(r"<<\1>>", s)
    s = s.replace("<" + ZWSP + "|", "<<").replace("<|", "<<").replace("|>", ">>")
    return s


def invisible_chars(s):
    found = []
    for ch in s:
        if ch in "\n\t\r":
            continue
        cat = unicodedata.category(ch)
        if cat in ("Cf", "Cc") or ch in INVISIBLE_EXTRA:
            found.append(f"U+{ord(ch):04X}")
    return found


def token_leaks(s):
    """Count leftover raw-token delimiters."""
    return len(LEAK_RE.findall(s))


def probe_weather():
    return {
        "type": "function",
        "function": {
            "name": "get_weather",
            "description": "Get current weather for a city.",
            "parameters": {
                "type": "object",
                "properties": {
                    "location": {"type": "string", "description": "City name"},
                    "unit": {"type": "string", "enum": ["c", "f"]},
                },
                "required": ["location"],
            },
        },
    }


def probe_convert():
    return {
        "type": "function",
        "function": {
            "name": "convert_currency",
            "description": "Convert an amount between currencies.",
            "parameters": {
                "type": "object",
                "properties": {
                    "amount": {"type": "number"},
                    "from": {"type": "string"},
                    "to": {"type": "string"},
                },
                "required": ["amount", "from", "to"],
            },
        },
    }


FILLER = (
    "Quarterly infrastructure review: the storage team reported steady growth "
    "in archival volume, the network team completed the switch firmware cycle, "
    "and the security team closed all medium-severity findings from the last "
    "audit. "
)

PROBES = [
    dict(
        id="plain-chat",
        purpose="simplest possible turn; sanity + latency baseline",
        max_tokens=32,
        messages=[{"role": "user", "content": "Reply with exactly one word: PONG"}],
        expect=lambda r: "pong" in (r.get("content") or "").lower(),
    ),
    dict(
        id="system-prompt",
        purpose="system message rendered + obeyed; system text must not leak into content",
        max_tokens=96,
        system="You are a pirate. Reply in one short sentence, ending with 'arr'.",
        messages=[{"role": "user", "content": "Say hello"}],
        expect=lambda r: (
            "arr" in (r.get("content") or "").lower()
            and "pirate" not in (r.get("content") or "").lower()
        ),
    ),
    dict(
        id="multi-turn-recall",
        purpose="prior assistant turn in history renders; recall across turns",
        max_tokens=512,
        messages=[
            {"role": "user", "content": "My name is Zachary. Reply with 'noted' and nothing else."},
            {"role": "assistant", "content": "noted"},
            {"role": "user", "content": "What is my name? One word."},
        ],
        expect=lambda r: "zachary" in (r.get("content") or "").lower(),
    ),
    dict(
        id="thinking-on-default",
        purpose="thinking defaults on: reasoning_content present, content clean",
        max_tokens=512,
        messages=[{"role": "user", "content": "A farmer has 12 cows and sells 5. How many left? One number."}],
        expect=lambda r: bool((r.get("reasoning") or "").strip()),
    ),
    dict(
        id="thinking-off-kwarg",
        purpose="enable_thinking=false via chat_template_kwargs: no reasoning, direct answer",
        max_tokens=128,
        chat_template_kwargs={"enable_thinking": False},
        messages=[{"role": "user", "content": "A farmer has 12 cows and sells 5. How many left? One number."}],
        expect=lambda r: not (r.get("reasoning") or "").strip() and "7" in (r.get("content") or ""),
    ),
    dict(
        id="tool-call-single",
        purpose="tools render; model emits a well-formed tool_call",
        max_tokens=256,
        chat_template_kwargs={"enable_thinking": False},
        tools=[probe_weather()],
        messages=[{"role": "user", "content": "What's the weather in Tokyo right now? Use the tool."}],
        expect=lambda r: bool(r.get("tool_calls"))
        and r["tool_calls"][0]["name"] == "get_weather",
        check_args=lambda r: "tokyo" in (r["tool_calls"][0]["arguments"] or "").lower(),
    ),
    dict(
        id="tool-result-continuation",
        purpose="assistant tool_call + user tool result in history; model continues to a final answer",
        max_tokens=128,
        chat_template_kwargs={"enable_thinking": False},
        tools=[probe_weather()],
        messages=[
            {"role": "user", "content": "Weather in Tokyo?"},
            {
                "role": "assistant",
                "content": None,
                "tool_calls": [
                    {
                        "id": "call_1",
                        "type": "function",
                        "function": {"name": "get_weather", "arguments": '{"location": "Tokyo"}'},
                    }
                ],
            },
            {"role": "tool", "tool_call_id": "call_1", "content": '{"temp_c": 9, "conditions": "rain"}'},
            {"role": "user", "content": "Based on that result, answer in one sentence."},
        ],
        expect=lambda r: bool((r.get("content") or "").strip()) and not r.get("tool_calls"),
    ),
    dict(
        id="tool-parallel",
        purpose="informational: does the model emit two tool_calls when asked for both?",
        max_tokens=256,
        chat_template_kwargs={"enable_thinking": False},
        tools=[probe_weather(), probe_convert()],
        messages=[
            {
                "role": "user",
                "content": "Use both tools: weather in Osaka, and convert 100 USD to EUR. Call both tools in one turn.",
            }
        ],
        expect=lambda r: len(r.get("tool_calls") or []) >= 2,
    ),
    dict(
        id="unicode-echo",
        purpose="non-ASCII survives render + generation; no invisible chars injected",
        max_tokens=96,
        messages=[
            {
                "role": "user",
                "content": "Repeat this exactly, nothing else: 日本語テスト — café 🎉 — naïve",
            }
        ],
        expect=lambda r: "日本語テスト" in (r.get("content") or "") and "café" in (r.get("content") or ""),
    ),
    dict(
        id="code-block",
        purpose="markdown/code fence renders and survives",
        max_tokens=256,
        messages=[{"role": "user", "content": "Write a 3-line Python hello world in a code block."}],
        expect=lambda r: "```" in (r.get("content") or "") and "print" in (r.get("content") or ""),
    ),
    dict(
        id="needle-in-context",
        purpose="mid-context needle after filler; long-prompt render + attention",
        max_tokens=512,
        messages=[
            {
                "role": "user",
                "content": (
                    FILLER * 12
                    + "Important note: the project codename is BLUE HERON. "
                    + "What is the project codename? One phrase."
                ),
            }
        ],
        expect=lambda r: "blue heron" in (r.get("content") or "").lower(),
    ),
    dict(
        id="math-determinism",
        purpose="exact arithmetic; catches token-level template corruption",
        max_tokens=32,
        messages=[{"role": "user", "content": "What is 17 * 23? Reply with just the number."}],
        expect=lambda r: "391" in (r.get("content") or ""),
    ),
]


def run_probe(base_url, model, key, p, timeout=90):
    body = {
        "model": model,
        "messages": ([{"role": "system", "content": p["system"]}] if p.get("system") else []) + p["messages"],
        "max_tokens": p["max_tokens"],
        "temperature": 0,
    }
    if p.get("tools"):
        body["tools"] = p["tools"]
    if p.get("chat_template_kwargs"):
        body["chat_template_kwargs"] = p["chat_template_kwargs"]

    req = urllib.request.Request(
        base_url.rstrip("/") + "/v1/chat/completions",
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "Authorization": f"Bearer {key}"},
    )
    t0 = time.time()
    rec = {"id": p["id"], "purpose": p["purpose"]}
    raw_content = raw_reasoning = ""
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            data = json.loads(resp.read())
        rec["latency_s"] = round(time.time() - t0, 2)
        choice = (data.get("choices") or [{}])[0]
        msg = choice.get("message") or {}
        rec["finish_reason"] = choice.get("finish_reason")
        rec["usage"] = data.get("usage")
        raw_content = msg.get("content") or ""
        raw_reasoning = msg.get("reasoning_content") or msg.get("reasoning") or ""
        rec["content"] = mask(raw_content)
        rec["reasoning"] = mask(raw_reasoning)
        rec["tool_calls"] = [
            {
                "name": tc.get("function", {}).get("name"),
                "arguments": mask(tc.get("function", {}).get("arguments") or ""),
            }
            for tc in (msg.get("tool_calls") or [])
        ]
    except urllib.error.HTTPError as e:
        rec["latency_s"] = round(time.time() - t0, 2)
        rec["http_error"] = e.code
        rec["error_body"] = mask((e.read() or b"").decode(errors="replace")[:500])
    except Exception as e:  # noqa: BLE001
        rec["latency_s"] = round(time.time() - t0, 2)
        rec["error"] = mask(f"{type(e).__name__}: {e}")

    # ---- checks ----
    checks = []
    if "error" in rec or "http_error" in rec:
        checks.append(("FAIL", "request error"))
    else:
        # scans run on RAW text; only counts/codepoints are ever recorded
        content, reasoning = raw_content, raw_reasoning
        fr = rec.get("finish_reason")
        if fr not in ("stop", "tool_calls", "length"):
            checks.append(("FAIL", f"unexpected finish_reason {fr!r}"))
        elif fr == "length":
            checks.append(("WARN", "finish_reason=length (budget artifact if thinking ran)"))

        leak = token_leaks(content) + token_leaks(reasoning) + token_leaks(
            json.dumps(rec.get("tool_calls") or [])
        )
        if leak:
            checks.append(("FAIL", f"{leak} raw special-token delimiter(s) in output"))

        inv = invisible_chars(content + reasoning)
        if inv:
            uniq = sorted(set(inv))
            checks.append(("WARN", f"invisible chars in output: {', '.join(uniq[:8])}"))

        if p.get("system") and p["system"][:40] in content:
            checks.append(("WARN", "system prompt text leaked into content"))

        if p.get("expect"):
            try:
                ok = p["expect"](rec)
            except Exception as e:  # noqa: BLE001
                ok = False
                checks.append(("FAIL", f"expect() crashed: {e}"))
            if ok and p.get("check_args"):
                try:
                    ok = p["check_args"](rec)
                except Exception as e:  # noqa: BLE001
                    ok = False
                    checks.append(("FAIL", f"check_args() crashed: {e}"))
            if ok:
                checks.append(("PASS", "expected outcome met"))
            elif not any(l == "FAIL" for l, _ in checks):
                checks.append(("FAIL", "expected outcome not met"))

        if p["id"] == "thinking-off-kwarg" and reasoning.strip():
            checks.append(("FAIL", "reasoning present despite enable_thinking=false"))

    rec["checks"] = checks
    rec["status"] = (
        "FAIL" if any(c[0] == "FAIL" for c in checks)
        else ("WARN" if any(c[0] == "WARN" for c in checks) else "PASS")
    )
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="qwen")
    ap.add_argument("--base-url", default="http://127.0.0.1:8000")
    ap.add_argument("--outdir", default=None)
    args = ap.parse_args()

    key = Path("/run/agenix/radiance_api_key").read_text().strip()
    ts = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    # default to scratch (systemd-tmpfiles sweeps it after 1d idle); pass
    # --outdir to keep a run deliberately
    default_outdir = Path("/tmp/agents/radiance-tmpl-battery/runs")
    outdir = Path(args.outdir) if args.outdir else default_outdir / ts
    outdir.mkdir(parents=True, exist_ok=True)

    results = []
    for p in PROBES:
        print(f"-> {p['id']} ...", flush=True)
        rec = run_probe(args.base_url, args.model, key, p)
        results.append(rec)
        (outdir / "responses.jsonl").write_text(
            "\n".join(json.dumps(r, ensure_ascii=False) for r in results) + "\n"
        )

    lines = [
        f"# Chat template battery — model `{args.model}`",
        f"UTC {ts} · base {args.base_url} · {len(results)} probes",
        "",
    ]
    for r in results:
        lines += [f"## {r['id']} — {r['status']}", f"*{r['purpose']}*", ""]
        meta = [f"latency {r.get('latency_s')}s", f"finish_reason `{r.get('finish_reason')}`"]
        u = r.get("usage") or {}
        if u:
            meta += [f"prompt_tokens {u.get('prompt_tokens')}", f"completion_tokens {u.get('completion_tokens')}"]
        lines.append(" · ".join(meta))
        for lvl, msg in r.get("checks", []):
            lines.append(f"- **{lvl}**: {msg}")
        if r.get("content"):
            lines += ["", "```", r["content"].strip(), "```"]
        if r.get("reasoning"):
            rt = r["reasoning"]
            if len(rt) > 1200:
                rt = rt[:1200] + " …[truncated]"
            lines += ["", "<details><summary>reasoning (masked)</summary>", "", "```", rt, "```", "", "</details>"]
        if r.get("tool_calls"):
            lines += ["", "tool_calls: " + json.dumps(r["tool_calls"], ensure_ascii=False)]
        if r.get("error") or r.get("error_body"):
            lines += ["", f"ERROR: {r.get('error') or r.get('error_body')}"]
        lines.append("")
    (outdir / "transcript.md").write_text("\n".join(lines))

    print(f"\n{'probe':<28}{'status':<8}{'finish':<12}{'lat':<8}checks")
    for r in results:
        checks = "; ".join(f"{l}:{m}" for l, m in r.get("checks", []) if l != "PASS") or "all pass"
        print(f"{r['id']:<28}{r['status']:<8}{str(r.get('finish_reason')):<12}{str(r.get('latency_s')):<8}{checks}")
    n_fail = sum(1 for r in results if r["status"] == "FAIL")
    n_warn = sum(1 for r in results if r["status"] == "WARN")
    print(f"\n{len(results)} probes: {len(results)-n_fail-n_warn} pass, {n_warn} warn, {n_fail} fail")
    print(f"records: {outdir}/responses.jsonl + transcript.md (all masked)")
    return 1 if n_fail else 0


if __name__ == "__main__":
    sys.exit(main())
