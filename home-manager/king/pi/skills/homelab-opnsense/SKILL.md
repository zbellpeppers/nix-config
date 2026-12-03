---
name: homelab-opnsense
description: "Use when working on the OPNsense router (192.168.5.1): reverse proxy / nginx app, ACME certificates, ports 80/443, reading /conf/config.xml, or why a router app won't start. Trigger signals: 'the router', 'opnsense', 'nginx on the router', 'reverse proxy', 'bpf.onl cert', 'ACME client', 'nginx won't start / flaps', 'port 443 in use'."
---

# OPNsense router (192.168.5.1)

Inspection and config walkthroughs for the OPNsense router over ssh (user
`zachary`, non-admin). SSH mechanics and the no-bash quirk: skill
`homelab-ssh`. Standing order during
investigations: **read-only** — UI changes are the user's to make; walk
them through one object at a time.

## Key facts

- **Whole router state lives in `/conf/config.xml`** (world-readable, ~3k
  lines). Every app (nginx, acme, webgui, firewall) persists a block there.
  This is the primary inspection surface — non-admin ssh can't see sockets
  (`sockstat`/`netstat` show only your own session) or `/var/log/*`
  (root-only).
- **UI field definitions**: each app's model XML is the source of truth for
  what the Web UI means:
  `/usr/local/opnsense/mvc/app/models/OPNsense/<App>/<App>.xml`
  (e.g. `.../Nginx/Nginx.xml`). Views: `.../mvc/app/views/OPNsense/<App>/`.
  Pull field lists from these instead of guessing at the UI.
- **No bash** — `/bin/sh` only. **No CLI package installer** — apps
  (plugins) are installed by the user in the Web UI.
- Version: `cat /usr/local/etc/easyrelease_version`
  (`opnsense -v` is not on PATH).
- ACME: `os-acme-client` is the cert authority for the domains — `*.bpf.onl`
  via DNS-01 (Porkbun), 4096-bit, auto-renew. Its block in `/conf/config.xml`
  carries the live `certRefId` and API tokens (never print token values).
- **Current port state (Dec 2026):** Web GUI moved to `http://192.168.5.1:8080`
  (off :80, http not https) to free 80/443 for the nginx app; the REST API
  rides the web server at `http://192.168.5.1:8080/api` (dedicated mcp-api
  user; creds in the `opnsense_api` ragenix secret). Confirm live state in the
  `<webgui>` block of `/conf/config.xml` before relying on this.
- **DNS cutover plan:** `*.bpf.onl` currently resolves to 192.168.5.11 (the
  Docker VM) via **Unbound**, with npmplus on the VM as the live reverse
  proxy. Full migration to nginx-on-router = flip the Unbound wildcard record
  to 192.168.5.1 AND point the WAN 80/443 port-forwards at the router itself
  (both together; until then everything works via the old path).

## Pitfalls

- **The Web GUI runs on lighttpd and owns ports 80/443 by default.**
  Installing the `os-nginx` app and enabling it makes nginx fail to bind and
  flap start/stop until the GUI is moved: System → Settings → Administration
  → HTTP port 80→8080, HTTPS port 443→8443 (user does this from the LAN).
  Check `<webgui>` in `/conf/config.xml` to see current GUI ports.
- **nginx app: one proxied domain = 4 objects** — upstream_server
  (host+port) → upstream (named group) → location (urlpattern + upstream
  ref) → http_server (servername, ports, cert). Missing/reordered steps
  make the UI look broken.
- **nginx location Match Type**: the dropdown lists nginx's location
  operators in GUI clothing — **`none`** = plain prefix (no modifier, the
  default you want), `exact match` = `=`, `case sensitive` = `~`,
  `case insensitive` = `~*`, `don't check regular expressions` = `^~`.
  There is no option literally called "prefix"; "Exact" on `/` proxies
  *only* the root URL.
- **Stale duplicate certs in the dropdown**: the cert picker can show two
  entries both labeled `*.bpf.onl (ACME Client)`. Verify the selected
  cert's uuid against the ACME client's `certRefId` in `/conf/config.xml`
  before trusting it.
- `grep`ing `/conf/config.xml` for app state: fine, but it contains DNS
  provider tokens and API keys — print structure/keys, never values.
- **The REST API masks missing auth as 404.** Without valid API key+sig
  headers, *every* route (even `/api/diagnostic/version`) answers
  `{"errorMessage":"Endpoint not found"}` — a 404-like body, not a 401.
  Don't conclude "endpoint doesn't exist" from that; the dispatcher is up.
- **The web GUI/API do not bind the router's loopback.** Probing
  `https://127.0.0.1:<gui-port>` from an ssh session returns 000 even when
  the service is healthy — probe the LAN address (192.168.5.1) from king
  instead.

## Verification

- App state: `ssh opnsense 'grep -n "<Nginx " /conf/config.xml'` → block
  present; pull the block with `sed -n` and check the key fields.
- After the user saves in the UI, re-pull the block and diff against the
  intended values (this caught a real cert mismatch and a Match Type
  bug in one session).
- Rendered config (if readable) / logs only with admin rights — otherwise
  judge from `/conf/config.xml` plus the user reporting UI status.
