#!/usr/bin/env shed
#
# rebuild.sh — NixOS rebuild wrapper (port of rebuild.xsh)
#
# Porting the /etc/nixos rsync version (backup → copy config → rebuild →
# restore-on-failure), NOT rebuild.bash: the flake can't see untracked
# files, the rsync can.
#
# Work through the steps in order. Each step names the rebuild.xsh code it
# comes from and gives a hint. Ask questions by step number.
#
# ─────────────────────────────────────────────────────────────────────────────
# STEP 1 (DONE): shebang. `#!/usr/bin/env shed` — finds shed in $PATH.
#
# ── STEP 2: strict mode ─────────────────────────────────────────────────────
# xsh source: n/a (Python has no equivalent; this is a shell idiom)
# Goal: make the script fail fast on errors, unset variables, and failing
# pipeline stages.
# HINT: one line, three things: -e, -u, and pipefail (a `set -o` option).
#      We discussed the one gotcha (commands in `if` conditions don't trip it).
#

set -eu -o pipefail

# ── STEP 3: constants ───────────────────────────────────────────────────────
# xsh source: the module-level block (git_commands, diff_commands, nix_etc,
#             nix_home)
# Goal: define nix_etc and nix_home. Note `os.path.join($HOME, "nix-config")`
#       has no shell equivalent you need — it's just string concatenation.
# For git_commands / diff_commands: lists don't map 1:1 to shell. Look at how
# rebuild.bash handles the same logic (two `case` statements in main). You may
# drop the list variables entirely and inline the patterns where they're used.
# Variables

nixconf_host="/etc/nixos"
nixconf_user="$HOME/nix-config"
git_commands=(boot switch)
diff_commands=(boot switch test)

# Future use
# if [[ " $git_commands " == *" $command "* ]]; then
#   ...
# fi

# ── STEP 4: backup_helper() ─────────────────────────────────────────────────
# xsh source: backup_helper(source, dest)
# Goal: a function taking source and dest that prints the sync message and
#       runs the rsync.
# HINT: POSIX function syntax is `name() { ... }`. Use $1 and $2 for the
#       parameters. The xsh f-string `↔️Syncing {source} TO {dest}` becomes an
#       echo with variable expansions. Watch the quotes around the arguments
#       (the xsh passes `nix_etc + "/"` — trailing slashes matter to rsync).
# CHECK: once written, verify it from an interactive shed session:
#       `. ./rebuild.sh` — wait, that runs main. For now, trust the syntax and
#       test helpers properly in STEP 17.

# stage_dotfiles — a cousin of what you need, in a different form
backup_helper() {
  printf 'Backing up %s -> %s\n' "$1" "$2"
  sudo rsync -a --delete --exclude '.git*' "$1" "$2"
}

# ── STEP 5: get_current_system() ────────────────────────────────────────────
# xsh source: get_current_system(command)
# Goal: a function that PRINTS the current system path to stdout (functions
#       "return" values via their stdout; the caller captures it with $(...)).
#       `boot` → readlink -f of the next-system profile, otherwise readlink -f
#       of /run/current-system.
# HINT: if/case on $1 picks the target, then one readlink command.
# PUNCHLINE: the xsh returns "" on exception. Under your strict mode from
#      STEP 2, a failing readlink would KILL the script. How do you make this
#      function print nothing and return 0 when the target doesn't exist?
#      (Think: error suppression on the command, plus one more operator.)
#
# ── STEP 6: git_action_helper() ─────────────────────────────────────────────
# xsh source: git_action_helper(commit_msg)
# Goal: print "Beginning git actions.", cd to nix_home, git add .,
#       git commit -m with the message, git push.
# HINT: $1 is the message. cd should be scoped or guarded (see STEP 8's note
#      on cd inside functions — same issue applies here).
#
# ── STEP 7: nvd_diff_helper() ───────────────────────────────────────────────
# xsh source: nvd_diff_helper(old_sys, new_sys)
# Goal: print the 📊 diffing message, run `nvd diff` on $1 and $2.
# PUNCHLINE: in the xsh, a failed nvd diff prints a warning and does NOT
#      abort — the rebuild already succeeded. Reproduce "try this, and if it
#      fails just warn" in POSIX. (One operator, no if needed. Reminder from
#      STEP 2: this operator makes set -e ignore the failure.)
#
# ── STEP 8: build_command() ─────────────────────────────────────────────────
# xsh source: build_command(command, *flags)
# Goal: cd to nix_etc, run `sudo nixos-rebuild` with the command and all
#       remaining flags.
# HINT: $1 is the command; the flags are $2..$N. `"$@"` with a twist, or
#      `shift` then `"$@"` — your choice.
# PUNCHLINE (important): `cd` inside a function changes the CURRENT shell's
#      working directory for everything after the function returns — the xsh
#      has this exact behavior (it never cd's back). You can preserve that
#      faithfully, or scope the cd so the function is cleaner. Both are
#      defensible; if you scope it, the idiom is a subshell: `( cd dir && cmd )`.
#
# ── STEP 9: main() — argument parsing ───────────────────────────────────────
# xsh source: main(*args), first ~7 lines (command/flags splitting)
# Goal: start `main() {`. Default the command to "switch" when no args given;
#       capture any remaining args into a flags array.
# HINT: ${1:-switch} handles the default (remember: -u from STEP 2 makes bare
#      $1 an error when no args). Then you need `shift` and an array:
#      flags=( "$@" ).
# CHECK: temporarily `return 0` at the end of main, uncomment the call in
#      STEP 17, and run `./rebuild.sh` / `./rebuild.sh boot --something` to
#      print $command and ${flags[@]} and confirm parsing.
#
# ── STEP 10: main() — setup ─────────────────────────────────────────────────
# xsh source: do_git / do_diff / user / old_sys lines
# Goal: decide do_git (boot|switch) and do_diff (boot|switch|test) via case
#      statements (see rebuild.bash for the shape), capture the current
#      username, and capture old_sys via $(get_current_system "$command").
# HINT: the xsh uses os.getlogin(). The matching POSIX command is `getlogin`
#      (there's also $USER and `whoami` — ask if you want the differences).
#
# ── STEP 11: temp dir + cleanup ─────────────────────────────────────────────
# xsh source: `with tempfile.TemporaryDirectory() as temp_build:` and the
#             `finally: sudo chown -R @(user) @(temp_build)`
# Goal: create a temp dir (mktemp -d) that will hold the /etc/nixos backup,
#       and guarantee cleanup even if the script dies mid-flight.
# HINT (shed's best trick — use it here): `defer` registers a command to run
#      when the current scope exits (LIFO: last registered runs first).
#      The xsh's finally chowns the temp dir BEFORE it's deleted, because
#      sudo-rsync filled it with root-owned files the user can't unlink.
#      How do you express "chown first, then rm -rf" with defers? Either
#      register two defers in the right LIFO order, or one defer holding a
#      brace group. Read `help defer` (or the wiki) before choosing.
# CHECK: `defer echo cleanup` + `exit 0` in an interactive session; the
#      deferred echo should fire on exit.
#
# ── STEP 12: backup + copy ──────────────────────────────────────────────────
# xsh source: the two backup_helper calls with their print lines
# Goal: print "Creating safety backup of system state to ...", back up
#      nix_etc → temp dir, print "Copying new config to /etc/nixos...",
#      copy nix_home → nix_etc.
# HINT: just two backup_helper calls. The xsh passes `nix_etc + "/"` and
#      `nix_home + "/"` — keep the trailing slashes (rsync's `dir/` vs `dir`
#      semantics differ).
#
# ── STEP 13: the rebuild, with failure handling ─────────────────────────────
# xsh source: the try/except around build_command (except arm: message,
#             restore backup, sys.exit(1))
# Goal: run build_command with the command and flags. On success print the
#      ✅ line; on failure print the FAILED message, restore /etc/nixos from
#      the temp backup, and exit 1.
# HINT: two valid styles, pick one (ask if you want a heads-up on the
#      behavioral difference — there is one, it's subtle):
#      a) bash-style: `if build_command ...; then ... else ...; fi`
#      b) shed-style: `try` ... `catch "message"; do <restore + exit> done`
#         — the direct port of the xsh's try/except; `help try` for syntax.
#
# ── STEP 14: post-success — flake.lock sync ─────────────────────────────────
# xsh source: the rsync + chown right after "Rebuild SUCCESSFUL"
# Goal: rsync nix_etc/flake.lock back into nix_home, then chown it to
#      user:users (it was copied over as root).
# HINT: this runs as the normal user, so NO sudo on the rsync (xsh: same).
#
# ── STEP 15: git prompt ─────────────────────────────────────────────────────
# xsh source: `message = input(...)` + the empty-check + git_action_helper
# Goal: when do_git, prompt "Please input your commit message: " on the same
#      line, read one line into a variable, and only run git_action_helper if
#      it's not empty/whitespace-only (else print the skip message).
# HINT: `read -r var` reads a line; shed's `read` supports a prompt flag —
#      check `help read`. For the whitespace check, rebuild.bash uses
#      ${message//[[:space:]]/} (strip-all-then-test — shed supports that
#      expansion form too); `[[ "$message" =~ ^[[:space:]]*$ ]]` also works.
#      Test whichever you pick in the interactive session first.
#
# ── STEP 16: the diff ───────────────────────────────────────────────────────
# xsh source: the `if do_diff:` block at the end of the try
# Goal: when do_diff, re-fetch the current system, and if it's non-empty AND
#      differs from old_sys, call nvd_diff_helper with (old, current).
# HINT: two test operators and &&, or an if. The xsh's `if current_sys and
#      current_sys != old_sys` maps almost word for word.
#
# ── STEP 17: entry point + how to test as you go ────────────────────────────
# xsh source: `if __name__ == "__main__": main(*args)`
# Goal: close main(), then call `main "$@"`.
# HINT: no __main__ guard needed — in shed, a script is just top-level code;
#      the call at the bottom IS the entry point.
# TESTING PATTERN (why this exists): until your helpers are written, keep the
#      `main "$@"` line COMMENTED OUT. Then you can source the file and
#      exercise pieces without triggering a rebuild:
#        shed -c '. ./rebuild.sh && get_current_system boot'
#        shed -c '. ./rebuild.sh && backup_helper /tmp/a /tmp/b && diff -r /tmp/a /tmp/b'
#      (Adjust the test invocations to real safe paths before running.)
#      Uncomment the call only at the end.
#
# ── STEP 18: install + first real run ───────────────────────────────────────
# Goal: chmod +x, then run the cheapest command first.
# HINT: `dry-run` builds everything but applies nothing — the cheapest end-to-
#      end test. `test` comes next (runs the new system in a namespace, also
#      no commit). Save `switch`/`boot` for when the dry runs look right.
#      Your shed aliases (nrt/nrs/nrb/...) still point at rebuild.xsh —
#      repointing them in the HM config is a separate step; ask when ready.
# ─────────────────────────────────────────────────────────────────────────────
