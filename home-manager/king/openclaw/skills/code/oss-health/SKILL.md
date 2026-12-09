---
name: oss-health
description: "Use when judging whether an open-source project is still maintained/abandoned, finding a project's real upstream or docs after its site died or repo moved, or drafting/porting a script in a language you don't use (live-test via nix shell if packaged, docs-verified draft if not); proving whether a language/tool has some feature; runtime-doesn't-match-docs; testing signal/TTY behavior. Trigger signals: 'is X still maintained', 'is X abandoned', 'still in development', 'project status', 'repo moved', 'archived?', 'Moved Permanently', 'website is down but project alive', 'rough draft in <language>', 'port the script to <language>', 'what do you think of <language/shell>', 'does X have <feature>', 'does it have something akin to <feature>', 'we're probably just missing it', 'is this a docs bug or a code bug', 'is X packaged on <distro>', 'repo deleted', 'no longer available', 'is it in the registry/list', 'X is not in the list'."
---

# oss-health

Evaluating project maintenance status and locating real upstream/docs.

## When to Use

- User asks "is X still updated / maintained / in development?"
- A project's website 404s or looks dead and you need the real home/docs.
- You must draft/port code in a language you don't use — live-test it
  if nixpkgs has it, docs-verified draft if not (see below).

Not for: nixpkgs availability (use skill `mcp-nixos`), pi-the-harness docs
(use skill `pi-config`).

## Procedure — maintenance recon

1. **GitHub metadata** (always `-sL`; renames return a redirect body):
   `curl -sL https://api.github.com/repos/<owner>/<repo> | jq '{archived, pushed_at, stargazers_count, open_issues_count, default_branch}'`
2. **Commit cadence** beats stars:
   `curl -sL "https://api.github.com/repos/<o>/<r>/commits?per_page=10" | jq -r '.[].commit.committer.date'`
   plus `/releases?per_page=5` and `/tags?per_page=5` for release rhythm.
3. **Repo moved?** The API answers HTTP 200 with
   `{"message":"Moved Permanently","url":"https://api.github.com/repositories/<id>"}`
   — follow that URL, or resolve by numeric id
   (`/repositories/<id>` works across renames). Search by name if the id
   is unknown: `api.github.com/search/repositories?q=<name>`.
   Real examples: `oilshell/oil` → `oils-for-unix/oils` (id 73847171),
   `elvish/elvish` → `elves/elvish`, `murex-shell/murex` → `lmorg/murex`
   (old paths 404; name search finds the new one immediately).
4. **GitHub is often a mirror.** Check README/homepage for the real
   upstream. Example: `redox-os/ion` on GitHub is a mirror; upstream is
   `gitlab.redox-os.org` — GitLab API:
   `curl -s "https://gitlab.redox-os.org/api/v4/projects/<owner%2Frepo>/repository/commits?per_page=10"`.
   For docs, list real paths via
   `/api/v4/projects/<owner%2Frepo>/repository/tree?path=<dir>` first,
   then fetch `…/-/raw/<branch>/<path>` — a wrong raw path saves an
   HTML 404 page (~88 lines) that looks like a real markdown file;
   `head`/`wc -c` what you fetched.
5. **Website dark ≠ project dead.** A fetch of a dead site returns a 404
   error body (searxng `web_url_read` renders
   `🚫 Website Error (404): Page not found`; here, `web_fetch`/`curl` error
   pages) — don't conclude abandonment from the fetch tool alone. Look for: the repo's own `doc/` dir
   (`api.github.com/repos/<o>/<r>/contents/doc`, then read via
   `raw.githubusercontent.com/<o>/<r>/master/doc/<file>.md`), a moved site
   (oilshell.org went dark 2016–2024 archive; new home oils.pub), and the
   maintainer's blog for status narratives (funding, pauses, resumptions —
   e.g. Oils paused Mar 2026 for a family emergency, commits resumed
   Sep–Nov 2026).
6. **Probing distro package-repo liveness when the vendor web UI blocks
   you** (openSUSE case, Dec 2026): the OBS web (`build.opensuse.org`)
   returns 403 bot-blocked to any fetcher, its search URLs 404, and
   `api.opensuse.org/search/published/...` needs auth (401). Don't burn
   turns on OBS web/API — probe the download mirror directory listings:
   `curl -s https://download.opensuse.org/repositories/<Project>/<distro>/<arch>/`
   and grep for `.rpm` hrefs. A "Resource is no longer available!" HTML
   page or an empty listing (self-link only) = project deleted/emptied;
   an rpm list = alive. **A 302 status code can hide a dead repo** — the
   redirect lands on the 404 page; read the body, not just `http_code`.
   Upstream README install pointers go stale too (pop-os/cosmic-epoch's
   openSUSE section pointed at `X11:COSMIC:Factory`, already gone) —
   verify the repo exists before recommending it.
7. **Report honestly**: "alive but low-intensity / in a lull / abandoned"
   with the dates and release tags that justify it. Single-maintainer
   projects carry key-person risk — say so.

## Procedure — drafting in a language you don't use

1. **Check installability first** (skill `mcp-nixos` — note: the mcp-nixos
   MCP server is NOT wired into this openclaw gateway; use the fallbacks it
documents, or `nix eval` against the flake's nixpkgs input). A NOT_FOUND
   on the bare name is not proof of absence — try `<name>-bin` variants
   and check the local machine first
   (`command -v <exe>`, `ls /run/current-system/sw/bin/`): the user may
   already have it installed (a wrong "mojo not packaged" premise — it
   ships as `mojo-bin`, already on PATH — produced a whole wrong analysis).
2. **In nixpkgs → live-test tier** (e.g. murex 7.4.2002 via
   `nix shell nixpkgs#murex`): install transiently, probe each construct
   with tiny throwaway snippets (`/tmp/t1.<ext>` …) before and while
   drafting — never run the whole draft against its real target when it
   does something destructive (rebuild, deploy). Live testing beats
   docs: it caught that murex has no `$()` (subshells are
   `${ command }`), that its array indexing is split-brain (0-based
   `$arr[0]` but 1-based `$arr[2..]` — the docs admit it), and it
   surfaced a genuine upstream nil-deref crash in murex's `args` builtin
   on any unknown `--flag` (still in master). On a crash, check upstream
   source + issue tracker before assuming your invocation is wrong.
3. **Not in nixpkgs → docs-verified tier** (ion isn't packaged): fetch
   the reference docs first (upstream `doc/`/manual via raw URLs or the
   GitLab tree API), never write syntax from memory — a memory-based ysh
   sketch got array/call forms wrong. Where docs are vague, read the
   tool's source (GitHub contents API + raw files) to pin real behavior.
   Label the output in the file header and in chat: **"syntax verified
   against <doc source>; NOT run-verified"**, mark untested lines
   `UNVERIFIED`, and name the constructs you'd test first.
4. Not packaged anywhere? Upstream tarballs / `nix build` from GitHub
   are the fallback (Oils ships release tarballs).
5. Note hard gates that affect scriptability (e.g. ysh requires
   `--unsafe-git` for anything touching git; `osh` alone can't parse OIL —
   needs `--oil`).
6. **Porting a script whose contract is restore/cleanup-on-failure**
   (`rebuild.sh`): test the **failure path
   first** — force a fast bogus failure (bogus version → 404 beats
   downloading the 117 MB success-path artifact), assert the target file
   restored byte-identical, no leftover temp dirs, correct exit code —
   then run the success path once. Ruby specifics (verified 3.4.13):
   `ensure` is the defer equivalent (runs on normal exit, exception, and
   Ctrl-C alike); `exit 1` inside `begin/ensure` runs the `ensure` block
   and exits clean, while `raise` prints a RuntimeError backtrace *after*
   your cleanup message — use `exit`/`abort` for clean failures.

## Proving a feature is (or isn't) there

When the user challenges a "X has no <feature>" claim (they will — check
hard before asserting):

1. **Keyword search is weak evidence in both directions.** A docs-search
   404 only means the search index missed it; a homepage grep hit on
   "defer" was an HTML `<script defer>` attribute, not a language feature.
   Never conclude presence or absence from a text hit alone.
2. **Absence proof = enumerate the complete lists.** Pull the tool's full
   builtin/command list and full hook/event list and scan them (e.g. murex:
   complete ~68-command builtin list, all 7 event types — no
   defer/trap/finally/onexit anywhere; `exit` documented "not scope
   aware"). A full enumeration beats absence-of-evidence.
   **GitHub contents API silently truncates big directory listings.**
   `GET /repos/<o>/<r>/contents/<dir>?per_page=1000` returns at most 1000
   entries and **ignores `page=2`** (identical first page back — verified
   Dec 2026 on zed-industries/extensions, 1614 entries). A name missing
   from that listing is NOT proof of absence. Use the git trees API:
   `GET /repos/<o>/<r>/git/trees/<branch>` → take the directory's `sha` →
   `GET /repos/<o>/<r>/git/trees/<sha>` and confirm `truncated: false`.
   Real case: a Zed extension registry check wrongly concluded
   one-dark-pro/toml/rainbow-csv were "not in the registry"; the user
   verified all three by hand (and said "don't reverify") — the trees API
   confirms they exist. When the user states they checked something
   themselves, apply their answer instead of re-running the check.
   Tree entries can also be **submodule pointers** (mode `160000`,
   type `commit` — e.g. Zed's `r` extension): the source lives in a
   separate repo, find it via the registry repo's `.gitmodules`;
   direct contents/raw fetches on such a path 404.
3. **Docs-vs-runtime contradiction → verify in source at the pinned
   version.** If the docs list a feature the runtime rejects (murex
   `onSignalReceived` docs list SIGTERM; the parser rejects it because
   `interrupts_linux.go` omits it), read the source **at the exact tag
   nixpkgs builds** (`v7.4.2002`, not just master) and check whether the
   packager patches it. No patch + runtime rejects ⇒ upstream bug; no
   reinstall or re-test can change the result — say so and stop.
   Docs can be wrong both ways: list signals the code rejects, accept
   dozens it doesn't document, and include uncatchable ones (SIGKILL,
   SIGSTOP) that can never fire.
4. **Skills neutralize knowledge gaps, not language gaps.** A good skill
   fixes sharp edges (`$()` doesn't exist, split indexing); it cannot give
   a language a missing primitive. Compare languages on the primitives,
   then state which gaps are documented-around vs. structural.

## Testing signal/TTY behavior — hand it to a human

1. **Non-TTY harnesses distort signal tests.** Backgrounding, `nix shell -c`,
   `script(1)`, and `timeout` wrappers all change signal delivery; a
   "handler never fired" result from such a harness is **unproven, not a
   finding** — label it that way and don't build conclusions on it.
2. **The right move: give the user a test script to run in their real
   terminal**, have them paste the raw output, and interpret it. Smoke-test
   the script's parseable parts first (does it run, write its log, tick?)
   before handing it over.
3. **Run it blind — user's explicit instruction.** Do not tell the user
   what to look for in the output; they paste the raw terminal output and
   log file, and you diagnose. Revealing expectations biases the report
   and your own reading of it.
4. **Verify the observation mechanism before trusting negative results.**
   A first draft used `>` for file redirect in murex (literal args — no
   file written), which silently invalidated an earlier "handler didn't
   run" finding. Test that the diagnostic channel itself works (file
   appears, line lands) before reading anything into its absence.

## Pitfalls

- `curl -s` (no `-L`) on a renamed repo silently yields the
  "Moved Permanently" JSON; `jq` on it returns nulls — looks like an
  empty/dead repo.
- `nix search nixpkgs <fragment>` does substring matching and buries the
  real package (searching "oil" surfaced soil/boilr/autosubst2, missed
  `oils-for-unix` 0.38.0). Never conclude "not in nixpkgs" from it —
  use mcp-nixos `info`.
- Star count says nothing about current maintenance; cadence and
  maintainer statements do.
- Bash muscle memory (`$()`, `then/fi`, `shift`, `"$@"`) is the top
  failure mode when porting scripts to a new language — probe the
  target's idioms with minimal snippets before drafting the whole
  script; three murex drafts died on `$()` alone.
- `curl -s` on a wrong GitLab raw path saves an HTML 404 page that
  parses like a real doc — always list the tree and inspect fetched
  files before trusting them.
- `nix shell <pkg> -c '…'` execs the command **without a shell** — `&&`,
  `|`, `>` are not interpreted (fails "unable to execute …: No such file
  or directory"). For anything but a single simple command, wrap:
  `nix shell nixpkgs#fish -c bash -c '…'`.
- `gh` CLI **is authenticated on king** (zbellpeppers via keyring, verified
  2026-12-09): `gh api repos/<o>/<r>` / `gh repo view` work for the metadata
  calls above; raw `curl` needs no auth but hits unauthenticated rate limits
  on heavy querying.

## Verification

A good answer cites: archived flag, last-commit dates, latest release tag
+ date, upstream location (if different from GitHub), and any public
status statement — and separates "active" from "maintained in a lull".