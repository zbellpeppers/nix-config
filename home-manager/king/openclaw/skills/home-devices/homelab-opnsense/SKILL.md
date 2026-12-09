---
name: homelab-opnsense
description: "Use when working on the OPNsense router (192.168.5.1): reverse proxy / nginx app, ACME certificates, ports 80/443, reading /conf/config.xml, forward proxies / Squid, gateway pinning and egress path ('which gateway does my traffic use', 'traffic goes through the vpn', 'bypass the vpn for one site'), or why a router app won't start. Trigger signals: 'the router', 'opnsense', 'nginx on the router', 'reverse proxy', 'bpf.onl cert', 'ACME client', 'nginx won't start / flaps', 'port 443 in use', 'squid on the router', 'egress via proton', 'policy based routing', 'proxy for one site', 'ZeroOmega', 'enable squid via api'."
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
- **Current port state (Dec 2026, second move):** Web GUI + REST API now on
  `https://192.168.5.1:8443` (TLS, self-signed cert — `curl -k` /
  `VERIFY_SSL=false`). History: GUI started on 80/443, moved to :8080 (http)
  to free 80/443 for the nginx app, then to :8443 (https); :8080 is now
  closed. The dedicated mcp-api user's creds live in the `opnsense_api`
  ragenix secret. The router's loopback doesn't bind the GUI — reach it from
  king at `https://192.168.5.1:8443`. Confirm live state in the `<webgui>`
  block of `/conf/config.xml` before relying on this.
- **GUI access must survive an nginx bounce.** Bouncing the nginx app
  (disable → enable) drops any session that rides it, and the Web GUI is
  served by lighttpd, not nginx — so the durable answer is to keep the GUI
  off nginx's path: `router.bpf.onl` is configured as a **redirect** vhost
  (an `http_rewrite` `/` → the GUI, flag `redirect`) that hands the browser
  straight to the GUI after one 302 hop. The redirect destination must track
  the GUI's address — currently `https://router.bpf.onl:8443` (already
  updated after the port move; re-check it whenever the GUI port changes).
  TCP
  passthrough is not an option: stream mode can't SNI-route, so a stream
  listener on 443 steals the port from every other vhost. Mechanism + API
  calls: skill `opnsense-nginx-vhosts`.
- **DNS cutover plan:** `*.bpf.onl` currently resolves to 192.168.5.11 (the
  Docker VM) via **Unbound**, with npmplus on the VM as the live reverse
  proxy. Full migration to nginx-on-router = flip the Unbound wildcard record
  to 192.168.5.1 AND point the WAN 80/443 port-forwards at the router itself
  (both together; until then everything works via the old path).
  Per-domain roll-out: Unbound **host overrides** (`domain → 192.168.5.1`),
  small batches of 5–10 with a test gate between batches; flip the wildcard
  only after every domain has an override. Specific local records take
  precedence over the wildcard — verify with
  `dig @192.168.5.1 <host>` after adding an override.
- **opnsense-mcp server** (king-side, self-maintained nix package
  `modules/opnsense-mcp-server` — lucamarien upstream v0.4.2, 81
  tools, wired via a python-scope `callPackage` of
  `modules.opnsense-mcp-server`; `OPNSENSE_URL=https://192.168.5.1:8443/api`,
  `OPNSENSE_VERIFY_SSL=false` for the self-signed cert): declared in pi's
  `mcp.json` and, as of 2026-12-09, in openclaw's
  `home-manager/king/openclaw/mcp.nix` (active after the next HM
  activation). Until then — and as a fallback — drive its domains via the
  router REST API (`/api/<app>/…`, skill `opnsense-nginx-vhosts` for the
  pattern).
  It is read-only
  (`OPNSENSE_ALLOW_WRITES=false` in both `pi/default.nix` and
  `openclaw/mcp.nix` — it was flipped to
  `true` for the nginx vhost migration, reverted 2026-12-07). It covers
  firewall, DNS, DHCP, ACME, HAProxy, … but has **no nginx app tools** —
  the nginx app must be driven via the MVC REST API directly.
- **API auth on this 26.7 build is HTTP Basic** (key as username, secret as
  password) — not the HMAC `X-Auth-Key`/`X-Auth-Sig` scheme. 25.7+ renamed
  endpoints camelCase → snake_case; the MCP package ships the mapping:
  `ENDPOINT_REGISTRY` in `opnsense_mcp/api_client.py` (logical name →
  (pre-25.7, 25.7+) paths) — find it with
  `fd -H 'api_client.py' /nix/store | rg opnsense` or read the upstream repo
  (github.com/lucamarien/opnsense-mcp-server). Read it before hand-rolling
  API calls. **Resolved:** the `/api` prefix on `:8443` is correct and HTTP Basic
  auth works (`/api/acmeclient/certificates/search` → 200 JSON). The 404s on
  `/api/nginx/…` in the migration session were *not* auth — they were
  nginx's all-lowercase action names; see skill `opnsense-nginx-vhosts`. The
  MCP client's own httpx base-URL join still drops `/api`, so prefer the REST
  API over MCP for anything nginx.
- **nginx app feature mapping** (`Nginx.xml` v1.35.2): everything npmplus
  uses is expressible — `https_only` (http_server), `websocket` (location),
  `http2` (http_server), HSTS/CSP via the `security_header` item type,
  TLS-to-upstream via `upstream.tls_enable` — **except X-Frame-Options:
  there is no field for it**; accepted as a known gap.

## What non-admin ssh can and can't see

Standing order is read-only, user `zachary`, so the visibility matrix drives
what is even diagnosable:

| Surface | Readable non-admin? |
|---|---|
| `/conf/config.xml` (all app state) | yes — primary surface |
| `/usr/local/opnsense/mvc/app/models/...` (UI field defs) | yes |
| `/usr/local/etc/nginx/nginx.conf` + fragments | yes (lags last start) |
| `netstat -rn -f inet` (the FIB) | **yes** — cheapest routing truth |
| `ifconfig <if>` / `ifconfig -a`, `route -n get <ip>` | yes — interface addrs, own egress iface |
| `fetch -q -o - https://api.ipify.org` (from the router) | yes — the router's own public egress IP |
| live pf ruleset / `route-to` | **no** (`/var/etc/pf.conf` is root-only) |
| `sockstat`, `/var/log/*`, other users' `ps` | no |

So: routing *decisions* (FIB, interface addrs) are verifiable; firewall
*rule* effects are not. Say so instead of guessing.

### config.xml vs. reality

- **Saved config can contradict observed behavior.** A session saw king
  egressing via the Proton tunnel while no saved rule pinned LAN→internet to
  it and the FIB default was clean (`default → <isp> via igc0`) — i.e. the
  running pf diverged from config.xml (leftover state after a router
  incident). Never conclude "config is wrong" or "my reading is wrong":
  measure the egress, report the divergence, and ask the user whether the
  observed path is intended before anyone saves a change.
- **Saving anything re-renders pf.** The moment the user enables an app or
  adds a firewall rule, OPNsense re-renders the whole ruleset from
  config.xml — invisible runtime state can vanish or flip. Always warn the
  user and diff the egress IP before/after.
- **`*_not` flags invert rule meaning.** A firewall-rule scan that
  ignores `source_not`/`destination_not` reads rules backwards: the
  "Allow access to proton vpn gateway" rules carry `destination_not=1`
  (dest = everything EXCEPT RFC1918 → gateway group), which is exactly
  how a whole false alarm ("Proton routing exists only in runtime state,
  `Default_Gateway_Group` is dead, first save will break egress") got
  manufactured. Always grep rule blocks for `*_not` before interpreting;
  when the user says "the current setup works", suspect your own parse
  first.
- **Expect debris.** This router carries leftovers from failed attempts:
  disabled app blocks (`<enabled>0</enabled>`), gateway groups whose tiers
  point at nothing, 1:1 NAT rules against subnets that exist on no
  interface, throwaway aliases (e.g. a `canary_test` host alias). Don't treat
  a block as live because it's present — check `enabled`/references, and ask
  "is this yours and still wanted?" A name in config.xml is not necessarily
  a rule: e.g. **"Block Proxy Bypass" is a firewall *category*** (the
  `<Category>` block), not a firewall rule — a `grep` hit there means nothing
  about filtering.

### Finding a field's real definition

Don't guess the app directory. `grep -rln "<term>" /usr/local/opnsense/mvc/app/models/OPNsense/`
— gateway groups, for instance, live under `Routing/GatewayGroups.xml` (tier
fields `item2`…`item5`, plus a legacy `<item>` kept for inline migration),
not under `Core/`.

### Driving the REST API for writes

Default remains read-only, but the user has authorized agent-driven API
writes when they ask (Dec 2026 Squid session: "back up the config then
make the changes yourself"). Procedure when authorized:

0. **Back up first**: `scp opnsense:/conf/config.xml
   /tmp/pi-scratch/config-backup-$(date +%Y%m%d-%H%M%S).xml`.
1. **Secret format**: `/run/agenix/opnsense_api` is env-style lines
   `OPNSENSE_API_KEY=<80ch>` / `OPNSENSE_API_SECRET=<80ch>` — NOT
   `user:secret`. Extract with
   `awk -F= '/^OPNSENSE_API_KEY/{print $2}' /run/agenix/opnsense_api`
   (never a `:`-split — that yields garbage creds and reads as a dead
   key / 404). Never echo the values; check lengths only.
2. **Discover endpoints from the views**: `grep -oE "api/[a-zA-Z/]+"
   /usr/local/opnsense/mvc/app/views/OPNsense/<App>/*.volt | sort -u`.
   Guessed names 404 (`proxy/settings/search` doesn't exist; the real
   read is `settings/get`). Firewall: `api/firewall/filter/addRule`,
   `api/firewall/filter/apply`.
3. **Field ids come from the form XML**: `/usr/local/opnsense/mvc/app/
   controllers/OPNsense/<App>/forms/main.xml` — id `proxy.general.enabled`
   → POST field `proxy[general][enabled]`.
4. **`settings/set` takes a form-encoded body**: a JSON body answers
   `500 Unexpected error`; `curl -X POST --data-urlencode
   'proxy[general][enabled]=1' …/settings/set` → `{"result":"saved"}`.
   A *wrong field name* also answers "saved" — always re-`settings/get`
   and confirm the value actually changed.
5. **Plugins with rendered config need `service/reconfigure` before
   start**: `proxy/service/start` on an un-rendered config returns ok but
   the daemon never appears (no process, dead port, connection timeout).
   `reconfigure` regenerates `/usr/local/etc/squid/squid.conf` (check
   its mtime) — then start/restart works.

### Diagnosing the egress path (procedure)

1. From king: `curl -s https://api.ipify.org`, then `tracepath -n -m 5 8.8.8.8`.
   A `pmtu 1420` hop is the WireGuard tunnel (all WG instances here use MTU
   1420) — that hop is the VPN, not the ISP.
2. Attribute the exit IP: `curl -s https://ipinfo.io/<ip>` or `whois`.
3. From the router: `netstat -rn -f inet | head` (FIB) and
   `fetch -q -o - https://api.ipify.org` (its own egress). If the router's
   own egress is the ISP while a LAN client's is the tunnel, the divergence
   is in forwarding/pf, not in the FIB.
4. `ssh opnsense 'grep -c "<rule uuid" /conf/config.xml'` bounds how many
   rules exist — if you've enumerated that many gateway-pinned rules, stop.
5. **Timebox it.** If the mechanism needs a privileged view you don't have,
   state the divergence, hand the user the plan that doesn't depend on it,
   and move on. Do not iterate a fifth hypothesis.

Known state (Dec 2026, post-Squid): king (192.168.5.30, LAN) egresses via
Proton WireGuard — produced by saved rule seq 151 (`lan` interface, source
`WG_VPN_Hosts`, `destination_not` RFC1918, gateway `Default_Gateway_Group`);
the router's own egress is the ISP. **Squid is live**: `enabled=1`, port
**3128**, bound to LAN, ACL `192.168.5.0/24` + safePorts 443/80; firewall
rule `a1a862f7-8688-4c6c-83db-9b6c446e1d80` (LAN, TCP 3128 → this firewall,
source 192.168.5.30, logged) applied via API. Squid's own fetches are
router-originated, so they don't match that LAN rule and egress via the ISP
by construction — proxied = ISP, direct = Proton (verified against
api.ipify.org). Client side on king: **ZeroOmega** (SwitchyOmega 3, MV3)
profile `ISP` → `192.168.5.1:3128`, wildcard conditions like
`*penfed.org` (ZeroOmega's matcher is looser than the original
SwitchyOmega's anchored regex — no trailing `*` needed; verify with the
toolbar icon, a non-matching rule silently falls back to Direct).
Pre-change config backup: `/tmp/pi-scratch/config-backup-20261205-104354.xml`.

## Pitfalls

- **The Web GUI runs on lighttpd and owns ports 80/443 by default.**
  Installing the `os-nginx` app and enabling it makes nginx fail to bind and
  flap start/stop until the GUI is moved (System → Settings → Administration;
  the user does this from the LAN). It has moved twice: 80/443 → :8080 (http)
  → :8443 (https, current). Check `<webgui>` in `/conf/config.xml` for the
  live GUI ports before assuming either.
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
  before trusting it. A stale trust-store cert (System → Trust →
  Certificates) is the same-named second row: a refid that appears exactly
  once in `/conf/config.xml` (its own definition) is safe to delete — user
  deletes from the UI.
- `grep`ing `/conf/config.xml` for app state: fine, but it contains DNS
  provider tokens and API keys — print structure/keys, never values.
- **Model XML parsing**: enum option tags shadow real item tags (a dropdown
  option `<upstream>Upstream</upstream>` is not the `upstream` item type).
  Pull a file to king and parse locally; anchor item extraction on
  `type="ArrayField"` and take fields as `<name type="...Field">` at the
  item's first nesting level.
- **npmplus DB snapshots go stale**: the local copy
  (`ssh pve-main "cat /mnt/nfs/docker/npmplus/data/npmplus/database.sqlite"`
  → `/tmp/npmplus.db`) must be re-pulled after the user edits npmplus, before
  generating anything from it. In `proxy_host`, active = `is_deleted=0 AND
  enabled=1`; `npmplus_auth_request` is a string (`'none'`), not an int.
  **`proxy_host` column names**: `domain_names` (JSON array of hostnames),
  `forward_host`, `forward_port`, `forward_scheme` — NOT `host`/
  `primary_host`/`primary_port` (a guessed schema fails with
  `sqlite3.OperationalError: no such column`). Also: the DB predates router
  port changes — e.g. it still carries `router.bpf.onl → :80`, which is nginx
  itself now (GUI lives on :8443 https); re-verify every backend port against live
  state before generating vhosts from it.
- **The opnsense MCP server is nix-managed now** (`modules/opnsense-mcp-server`,
  wired in pi's `mcp.json`) — it can no longer vanish the way the old uv-tool
  install did (a `~/.local` cleanup emptied `uv tool list` and took the binary
  with it in Dec 2026, which reads exactly like "MCP server down"). If the
  opnsense MCP tools disappear, check the entry in
  `home-manager/king/pi/default.nix` and whether `./rebuild.sh` has run since —
  not `uv tool list`.
- **The REST API masks missing auth as 404.** Without valid API key+sig
  headers, *every* route (even `/api/diagnostic/version`) answers
  `{"errorMessage":"Endpoint not found"}` — a 404-like body, not a 401.
  Don't conclude "endpoint doesn't exist" from that; the dispatcher is up.
- **A dead key pair is a 401, not a 404**: if the key/secret was deleted or
  rotated on the router side, HTTP Basic auth fails with `{"status":401,
  "message":"Authentication Failed"}` on *every* endpoint — including the
  previously known-good `/api/acmeclient/certificates/search`. Test that
  endpoint as a canary before debugging a specific controller. A fresh mtime
  on `/run/agenix/opnsense_api` doesn't prove the key is live. Recovery:
  user regenerates the key (GUI → System → Access → Users), then update
  `secrets/opnsense_api.age` + rebuild.
- **The web GUI/API do not bind the router's loopback.** Probing
  `https://127.0.0.1:<gui-port>` from an ssh session returns 000 even when
  the service is healthy — probe the LAN address (192.168.5.1) from king
  instead.
- **A 403 `Untrusted request` on the GUI self-vhost (`router.bpf.onl`) was
  the nginx side, not the GUI.** Mid-migration the self-vhost 403'd while
  direct `:8080` returned 200; the root cause was a stale running nginx
  config falling through to the npmplus default server. A true stop→start
  (GUI: disable, then re-enable the nginx app — "restart" can degrade to a
  failing reload) fixed it; `router.bpf.onl` then served the GUI login page
  through the vhost with no trusted-proxy knob. See skill
  `opnsense-nginx-vhosts` for the diagnosis.

## Verification

- **Smoke-test a vhost before any DNS change** — hit the router IP directly
  with a `Host:` header: `curl -s -o /dev/null -w '%{http_code} ->
  %{redirect_url}\n' http://192.168.5.1/ -H 'Host: <domain>'` (expect
  302→https), `curl -sk -o /dev/null -w '%{http_code}\n'
  https://192.168.5.1/ -H 'Host: <domain>'` (expect 200 from the upstream),
  and `echo | openssl s_client -connect 192.168.5.1:443 -servername
  <domain> | openssl x509 -noout -subject -enddate` for the cert.
- App state: `ssh opnsense 'grep -n "<Nginx " /conf/config.xml'` → block
  present; pull the block with `sed -n` and check the key fields.
- After the user saves in the UI, re-pull the block and diff against the
  intended values (this caught a real cert mismatch and a Match Type
  bug in one session).
- Rendered nginx config **is** readable over ssh (non-admin): the live file is
  `/usr/local/etc/nginx/nginx.conf` plus the per-object `include
  <uuid>_pre|_post/*.conf` fragments it references — but it reflects the last
  *start*, so it lags config.xml until a stop→start. The plugin's Jinja
  templates (`/usr/local/opnsense/service/templates/OPNsense/Nginx/*.conf`)
  show how a stored object renders, which is how to predict the generated
  lines before paying for a bounce. Runtime logs still need admin rights —
  otherwise judge from `/conf/config.xml` plus the user reporting UI status.
