---
name: homelab-ssh
description: "Use when ssh-ing from king to a homelab box (pve-main, pve-host, opnsense, the NAS) or debugging a failed remote command. Trigger signals: 'ssh into pve-main', 'check the homelab server', 'ssh to the router', remote 'xonsh: To log full traceback' in ssh output, 'Host key verification failed', 'Permission denied (publickey)' on a LAN host."
---

# SSH into the homelab from king

The agent runs on the primary PC (king) and reaches homelab boxes over the
LAN (192.168.5.0/24) with the user's own keys from `~/.ssh/` (e.g. the
passphrase-less `id_ed25519`).

Known hosts (as of 2026-12, pre-XCP-ng migration):

| Host | IP | What it is |
|---|---|---|
| `opnsense` | 192.168.5.1 | Router; user `zachary` |
| `pve-host` | 192.168.5.10 | Proxmox host; user `root` |
| `pve-main` | 192.168.5.11 | Debian 13 Docker VM (19 stacks); user `zachary` |
| `pve-haos` | 192.168.5.13 | VM on pve; user `zachary` (role not verified here) |
| (NAS) | 192.168.5.15 | NFS server: `192.168.5.15:/mnt/main_8tb_redundant/nfs` |
| `queen` | 192.168.5.40 | Second PC; user `sarah` — not a homelab box, but the alias exists |

Host aliases live in `~/.ssh/config` — use the alias, not the IP.

## When to Use

- Any read-only or approved inspection of a homelab box over ssh.
- A remote command returned an xonsh traceback, a Python `SyntaxError`, or
  `grep: <word>: No such file or directory` noise.

Not for: the XCP-ng install itself (boot/BIOS/installer UI is human-only),
or anything the user hasn't approved — during investigations the standing
order is **read-only, no changes**.

## Procedure

1. **Check the remote login shell first.** The homelab boxes run **xonsh**
   as the login shell. A bare `ssh host '<one-liner>'` sends the string to
   xonsh, which chokes on bash idioms (escaped `$`, quoting, pipelines with
   special chars) with a traceback:
   `xonsh: To log full traceback to a file set: $XONSH_TRACEBACK_LOGFILE`.
2. **Wrap remote commands in `bash -c`:**
   `ssh pve-main 'bash -c "<your command>"'`
   — or keep the one-liner plain POSIX with no `$`-escaping at all.
3. **Complex logic → script file, not one-liner.** Nested quoting over ssh
   breaks silently and confusingly (word-split fstab fields hitting `grep`;
   `python -c` with f-strings → `SyntaxError: '{' was never closed`).
   Write the script locally (or to `/tmp/x` on the remote), then run
   `ssh host 'bash /tmp/x'`.
4. **New host, `Host key verification failed`** (ssh runs with
   `BatchMode=yes`, so it can't prompt): do **not** blindly set
   `StrictHostKeyChecking=no`. `ssh-keyscan` the host, compare against the
   existing `known_hosts` entry (missing = fine to add; *changed* = tell the
   user — possible router swap/restore), then append.
5. **`Permission denied (publickey)`** = the user's key is not authorized on
   that box. Stop and give the user the exact UI step (OPNsense: Web UI →
   System → Accounts → user → SSH public key). Don't retry-loop.
   On OPNsense there is a second, sneaky cause: an account with **Shell =
   "none"** is dropped by ssh entirely, even with a valid key. Fix: same
   account page, set Shell to `/bin/sh` (OPNsense has no bash).
6. Secrets discipline: when grepping remote configs (`/conf/config.xml`,
   `.env` files), print structure/keys, never token values. **Filter inside
   the same ssh command, not afterwards** — a bare `sed -n 'A,Bp'` of a
   WireGuard/OpenVPN/ACME block dumps private keys and PSKs straight into the
   transcript, and it is already leaked by the time you notice. Pattern:
   `ssh host 'sed -n "A,Bp" /path' | grep -vEi 'psk|preshared|private.?key|<PrivateKey>|token|password'`
   (or grep the key tags you want, as in the rule summaries below). If a leak
   does happen, say so in the reply and point at the rotation path — don't
   quietly move on.
7. **Complex parsing → filter locally, not with a remote awk program.**
   `ssh host 'awk "..." /conf/config.xml'` needs `$0` escaped as `\$0`
   through two shell layers, and `print a": "b | c` is a *pipe to a command*,
   not concatenation — it fails with `awk: syntax error`. Prefer
   `ssh host 'sed -n "A,Bp" file' | grep -E '<(tag1|tag2)>'` (local filter),
   or `ssh host 'grep -nE "<tag" file'` for line numbers you then read with a
   second `sed -n`. One ssh round trip, no quoting minefield.

## Box-specific quirks

- `opnsense` (192.168.5.1): **no bash** — only `/bin/sh` (POSIX). The
  `bash -c` wrap fails with `127`; use plain POSIX one-liners (or the
  script-file pattern). **No `rg`, no `fd`** — only `grep`/`find`.
  `ssh opnsense 'rg -l <pat> 2>/dev/null'` prints nothing at all (the
  `rg: not found` is stderr, discarded), which looks exactly like "no
  matches" and sends you hunting the wrong files. Probe with `grep -r`, and
  drop `2>/dev/null` when checking whether a tool even exists.
  `opnsense -v` is not on PATH (checked
  `/local/sbin` and `/usr/local/sbin`) — get the version with
  `cat /usr/local/etc/easyrelease_version`. Non-admin user: `sockstat`/`netstat`
  show only your own sockets and `/var/log/` is root-only — diagnose state
  from `/conf/config.xml` (world-readable) instead. Deeper OPNsense notes:
  skill `homelab-opnsense`.

## Pitfalls

- xonsh remote shell: the #1 cause of "weird" ssh one-liner failures on the
  xonsh boxes; always `bash -c` (except opnsense — no bash, see above).
- Quoting over ssh: every extra nesting level (local xonsh → ssh → remote
  shell) is a new quoting context; when in doubt, use a script file.
- **Port probing from king: never `bash /dev/tcp/host/port`** — it hangs
  forever on firewalled/dropped ports (the whole loop stalls, user has to
  abort). Use `curl -sk -o /dev/null -w '%{http_code}' --max-time 3
  http://host:PORT/` per port instead.
- **king has no `traceroute` and no `mtr`** — only `tracepath`.
  `command -v traceroute mtr tracepath` first; `tracepath -n -m 5 <ip>` is the
  working path/MTU probe (a `pmtu 1420` hop = a WireGuard tunnel).
- **`grep -c` with zero matches exits 1**, so a compound `ssh … 'grep -c …; …'`
  reports `Command exited with code 1` even when the second half succeeded —
  not a remote failure.
- The XCP-ng migration changes this topology (new host, XOA VM); re-verify
  the table above after the swap.

## Verification

- `ssh <alias> 'bash -c "echo ok && whoami"'` returns `ok` + the expected
  user with no traceback.
