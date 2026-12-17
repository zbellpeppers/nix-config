---
name: nginx-vhosts
description: "Create, modify, or debug reverse-proxy vhosts in the OPNsense os-nginx plugin via its MVC REST API (batch migration from npmplus/Caddy, adding domains, 'Endpoint not found' on nginx API calls, result:failed on nginx adds, redirects instead of proxies, vhost smoke tests). Trigger signals: 'add a vhost to opnsense', 'migrate domains to the router nginx', 'os-nginx api', 'nginx on the router won't proxy', 'untrusted request 403', 'http_rewrite', 'redirect instead of proxy', 'setlocation endpoint not found', 'toggling nginx kills my session'."
---

# OPNsense os-nginx vhosts via the MVC API

Programmatic vhost management for the os-nginx plugin (192.168.5.1), as
worked out during the npmplus → nginx migration. The MCP server
(`opnsense-mcp`, 81 tools) has **no nginx tools** — drive the REST API
directly.

## When to Use

- Creating vhosts (upstream_server → upstream → location → http_server)
- Batch-migrating proxy definitions (state-file pattern below)
- Debugging `{"errorMessage":"Endpoint not found"}` or `{"result":"failed"}`
  on nginx API calls
Do NOT use for: firewall rules, DNS/Unbound, ACME — the MCP server covers
those (`tool_search` for `opn_*`).

## API facts (verified on OPNsense 26.7, os-nginx 1.36)

- Base: `https://192.168.5.1:8443/api/nginx/settings/` — the GUI port is in
  the URL; the API rides on the web server. (GUI moved 80/443 → :8080 →
  :8443 https; confirm the current port in the `<webgui>` block of
  /conf/config.xml.) The GUI cert is self-signed — every curl needs `-k`.
- Auth: **HTTP Basic** with the API key/secret
  (`Authorization: Basic base64(key:secret)`). NOT the X-Auth-Key/HMAC
  scheme — HMAC-signed requests just 404. Build the header with newlines
  stripped (`printf '%s:%s' "$KEY" "$SECRET" | base64 -w0 | tr -d '\n'`):
  a stray newline splits the `-H` argument and curl falls back to an
  interactive "Enter host password" prompt that hangs non-interactive calls.
- Credentials: `/run/agenix/opnsense_api` (ragenix; plain `KEY=value` lines).
  Pull them with `rg '^OPNSENSE_API_KEY=' /run/agenix/opnsense_api | cut -d= -f2- | tr -d '\n'`,
  stage into `chmod 600` `/tmp/.opn_key` / `/tmp/.opn_secret` once per session
  (many curl calls), and `shred -u` them when finished — keep them out of
  repeated command strings and never echo the values. Read them back with
  `read -r OPN_KEY < /tmp/.opn_key || true` — never `$(cat ...)` on these
  files: the harness intermittently mangles the substitution (written files
  arrive as `***`; commands die with exit 126 or syntax errors). Detail:
  memory gotcha `pi-harness-tool-quirks`.
- **Dead key pair → 401 everywhere** (not 404): the ACME canary endpoint
  (`/api/acmeclient/certificates/search`) separates credential vs controller
  problems — full detail + recovery in skill `opnsense`.
- Action names are **all lowercase**: `searchhttpserver`, `addhttpserver`,
  `delhttpserver/<uuid>` (POST), `setupstreamserver`, `addupstream`,
  `addlocation`, … per item: `search/get/add/del/set` + item name.
- The `post_field` wrapper **drops the underscore for some multi-word
  items**: `http_server` → `httpserver`, `http_rewrite` → `httprewrite`;
  `upstream_server` keeps its underscore. Don't guess per item — read the
  mapping straight off the controller (`/usr/local/opnsense/mvc/app/controllers/OPNsense/Nginx/Api/SettingsController.php`):
  `ssh opnsense 'grep -n "addBase\|setBase" <that file>'`
  → each line reads `addBase('<action-name>', '<model item>')`; the first
  arg is the URL action *and* the form wrapper, the second the model path.
- **`set<item>` requires the UUID in the URL path**:
  `POST …/setlocation/<uuid>`. The bare `…/setlocation` has no matching
  route and answers `{"errorMessage":"Endpoint not found"}` — the same body
  as the auth-missing and camelCase-action 404s, so rule out the path first.
  (`setBase` also bails to a bare `{"result":"failed"}` on a non-POST or a
  non-UUID path segment.)

## Payload rules

1. **Form-encoded** (`application/x-www-form-urlencoded`), fields wrapped:
   `upstream_server[server]=192.168.5.11&upstream_server[port]=8061`.
   JSON bodies fail silently.
2. **Full-model validation applies to `add`**: every field of the item must
   be present, and select fields must be valid option values (e.g.
   `verify_client=off`, `proxy_intercept_errors=Inherit`, `matchtype=""` for
   prefix). Capture a complete template once from a known-good vhost:
   `GET .../searchhttpserver` (and the other three search endpoints)
   return all fields with stored values.
3. **`set<item>/<uuid>` merges — it does NOT need the full model.** Posting
   one field (`location[rewrites]=<uuid>`) saved cleanly and left every
   other field intact (re-read the row to confirm). For a single-field
   change on an existing object prefer that over resending a whole template;
   strip the `%<field>` display keys if you do resend.
4. Response `{"result":"saved","uuid":"…"}`. Diagnostics:
   - `{"result":"failed"}` with **no** `validations` key → the `hasPost`
     gate: wrong action name, wrong field-wrapper name, or a missing URL
     uuid on a `set` action.
   - `{"result":"failed","validations":{"<wrapper>.<field>":"…"}}` → real
     field validation; fix the named field. `"Text does not validate."` means
     a `<Mask>` in the model XML rejected it — read the mask, don't guess:
     e.g. `http_rewrite.description`/`.destination` are `/^[^" \t]+$/`, i.e.
     **no spaces** (`router_gui_redirect`, not `router gui redirect`).

## Vhost object graph (per domain)

```
upstream_server  description, server, port, priority
      └─ upstream      description, serverentries=<server uuid>
            └─ location  description, urlpattern="/", upstream=<up uuid>,
                         websocket="1"
                  └─ http_server  servername, listen_http_address="80",
                     listen_https_address="443", certificate=<cert refid>,
                     locations=<loc uuid>, https_only="1", http2="1",
                     tls_protocols="TLSv1.2,TLSv1.3"
```
Live `*.bpf.onl` ACME cert refid: `69e386bd460ae`. Writes take effect
immediately (no separate reload action; ServiceController only has
stop/status/vts).

## Batch pattern

Keep a state file (domain → the four UUIDs + backend) so batches are
idempotent and rollback is `del<location>/<upstream>/<upstreamserver>` per
domain. If a batch fails midway, find partials by description in the
search endpoints and delete them before retrying.

Before a DNS cutover: sweep every backend (curl each `server:port`) and
sync the router's vhost list to the source of truth (npmplus's active
`proxy_host` rows) — delete vhosts the user dropped there. Expect some
dead backends; 400/401 on bare `/` just means the server wants a path or
auth, it is up.

## Redirect a vhost instead of proxying it

Use when the user's real complaint is that bouncing nginx drops their session
(`router.bpf.onl` → GUI): don't try to make the proxy sturdier, take the
service **out of nginx's path**. TCP/stream passthrough can't share port 443
(no SNI routing — it hijacks the port from every other vhost), so the
workable shape is a redirect:

1. `POST …/addhttprewrite` with wrapper `httprewrite`:
   `description` (no spaces), `source=/`,
   `destination=https://192.168.5.1:8443`, `flag=redirect` (302, not
   `permanent` — undoable).
2. Attach it: `POST …/setlocation/<location-uuid>` with just
   `location[rewrites]=<rewrite-uuid>`.
3. Leave the old proxy chain in place — the `rewrite` directive is emitted
   ahead of `proxy_pass`, so it short-circuits and the chain is dead weight
   that doubles as instant rollback (detach the rewrite = proxy again).

The browser still rides nginx for the single 302 hop; after that the session
lives on the backend's own port and nginx toggles can't touch it.

**Read the render before asking for the bounce.** The plugin's Jinja
templates are readable over ssh:
`/usr/local/opnsense/service/templates/OPNsense/Nginx/{http,location,streams}.conf`
(e.g. `location.conf` emits
`rewrite {{ rewrite.source }} {{ rewrite.destination }} {{ rewrite.flag }};`
from `location.rewrites.split(',')`). Confirming the exact directive up front
means the user only has to stop→start once.

## After any change batch

Remind the user: **disable and re-enable nginx in the GUI** (Services →
Nginx) after each batch of vhost changes. A plain reload can silently fail
(e.g. `bind() :80 failed`) and keep serving the last clean start's config —
new vhosts then never match and requests fall through to the default server.
**API stop/start does NOT render either** (verified Dec 2026: `add*` calls
returned `saved` and config.xml persisted, but the rendered nginx.conf had no
new server block even after `core/service/restart` and a full API stop→start;
`configctl template reload nginx` → `ERR`). Only the GUI disable→enable cycle
triggers configd's config.xml → nginx.conf render. Verify with
`ssh opnsense 'grep -c <servername> /usr/local/etc/nginx/nginx.conf'` before
declaring victory.

## Pitfalls

- Unexplained `{"result":"failed"}`: run a canary write with a known-good
  MCP tool (add + delete a firewall alias via `opn_add_alias`) — one call
  rules out auth/permissions and localizes the failure to the nginx
  controller before you read PHP.
- 404 `Endpoint not found` on `/api/nginx/…`: camelCase action names, the
  generic `/api/services/nginx/…` path, or a `set<item>` call with the uuid
  missing from the URL — none of those routes exist.
- Model XML parsing: enum option tags (e.g. `<upstream>Upstream</upstream>`)
  shadow the real item tags; anchor on `type="ArrayField"`.
- `get<item>?uuid=` returns UI form state (all options, unreliable
  selected flags) — use `search<item>` rows for stored values.
- Deleting: **parents first** — `delhttpserver` → `dellocation` → `delupstream` →
  `delupstreamserver`. Child-first deletes 500 with "Item … in use by".
- 403 `Untrusted request` (17-byte text/plain, CSP/XFO headers) = the request
  fell through to the **default server** (first vhost in the generated config)
  which proxied to npmplus. Cause: stale running config — nginx *reload* can
  silently fail (e.g. `bind() :80 failed`) and keep serving the last clean
  *start*'s config. Verify vhost matching with a random-Host curl; fix with a
  true stop→start, not restart.
- A backend can *also* answer 403 `Untrusted request` when the **app's**
  trusted-proxy list lacks the router IP (192.168.5.1) — a compose/env
  change on the VM, not an nginx problem. Do not assume this first: in the
  migration, every such 403 turned out to be the stale-config fallthrough
  above (homebox/traccar returned 200 right after a true stop→start, with
  no app-side trusted-proxy changes at all).
- **A vhost that TIMES OUT (curl 000/exit 28), not 502s, is usually a
  backend-side L3/L4 problem, not a router problem**: the router's objects
  can be perfectly intact and rendered while the backend binds loopback
  (unreachable from a proxy on a different host) or the backend host's
  firewall drops the proxy's SYNs (timeout) vs refuses (fast 502). Before
  touching router objects, check the backend's listen address and host
  firewall; the fix is backend bind + firewall rule with the router
  untouched (openclaw.bpf.onl, 2026-12-17: chain intact all along; gateway
  was loopback-bound behind a dropping firewall — `bind = "lan"` + a
  router-only allow rule restored it, no GUI stop→start needed).
- Some backends are TLS upstreams (npmplus DB: `forward_scheme=https`; 3 of
  37 in the migration — crafty, frigate, nginx). Set the TLS fields on the
  upstream object; a TLS backend proxied as plain http breaks silently.
- The get-endpoints' wrapped shape (`{"location": {…}}`) differs from
  the search endpoints — `search<item>` returns `{current, rowCount, rows,
  total}`: iterate `.rows[]` (rows are flat; strip `%field` display keys
  for payloads). Don't mix them.
- **`rg`/`fd` do not exist on the router** — `rg -l … 2>/dev/null` returns
  empty output that reads as "no matches". Use `grep -r`; never pair a tool
  probe with `2>/dev/null`. Detail: skill `ssh`.
- Don't diagnose a 403 as per-vhost before checking whether it's global:
  curl an **existing known-good vhost** through the same listener (it should
  still be 200) and compare the failing host's body to a random-unmatched
  Host's body — identical 17-byte `Untrusted request` = default-server
  fallthrough (stale running config), not an app-side trusted-proxy issue.

## Verification

- Object graph: trace http_server.locations → location.upstream →
  upstream.serverentries → upstream_server.server:port per domain.
- Serve check: `curl -s -o /dev/null -w "%{http_code}" http://192.168.5.1/ -H "Host: <domain>"`
  → 302; same on `https://…:443` with `-k` → app's own status (200, or the
  app's 403 if trusted-proxies pending).
- Cert: `echo | openssl s_client -connect 192.168.5.1:443 -servername <domain> 2>/dev/null | openssl x509 -noout -subject -enddate`
- Persistence: `grep -c "<servername><domain><" /conf/config.xml` → 1.
- Rendered config (readable over ssh, but it is the **last start's** config —
  it only gains new objects after a stop→start):
  `ssh opnsense 'grep -n "include" /usr/local/etc/nginx/nginx.conf'` shows
  per-object `include <uuid>_pre|_post/*.conf` hooks; grep the file for the
  servername / rewrite line to see what nginx is actually serving now.
