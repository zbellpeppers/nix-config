---
name: opnsense-nginx-vhosts
description: "Create, modify, or debug reverse-proxy vhosts in the OPNsense os-nginx plugin via its MVC REST API (batch migration from npmplus/Caddy, adding domains, 'Endpoint not found' on nginx API calls, result:failed on nginx adds, vhost smoke tests). Trigger signals: 'add a vhost to opnsense', 'migrate domains to the router nginx', 'os-nginx api', 'nginx on the router won't proxy', 'untrusted request 403'."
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

- Base: `http://192.168.5.1:8080/api/nginx/settings/` — the GUI port is in
  the URL; the API rides on the web server. (GUI moved 80 → 8080 to free
  80/443 for nginx; confirm current port in the `<webgui>` block of
  /conf/config.xml.)
- Auth: **HTTP Basic** with the API key/secret
  (`Authorization: Basic base64(key:secret)`). NOT the X-Auth-Key/HMAC
  scheme — HMAC-signed requests just 404. Build the header with newlines
  stripped (`printf '%s:%s' "$KEY" "$SECRET" | base64 -w0 | tr -d '\n'`):
  a stray newline splits the `-H` argument and curl falls back to an
  interactive "Enter host password" prompt that hangs non-interactive calls.
- Credentials: `/run/agenix/opnsense_api` (ragenix; plain `KEY=value` lines).
- **Dead key pair → 401 everywhere**: if the key/secret was deleted or
  rotated on the router side, every endpoint answers HTTP 401 with
  `{"status":401,"message":"Authentication Failed"}` — including the
  known-good `/api/acmeclient/certificates/search`. Rule out controller vs
  credential problems by hitting that ACME canary endpoint first. A fresh
  mtime on `/run/agenix/opnsense_api` does NOT prove the key is live — the
  file can be re-encrypted around a dead key. Fix path: user regenerates the
  key in the OPNsense GUI (System → Access → Users), then update
  `secrets/opnsense_api.age` and rebuild.
- Action names are **all lowercase**: `searchhttpserver`, `addhttpserver`,
  `delhttpserver/<uuid>` (POST), `setupstreamserver`, `addupstream`,
  `addlocation`, … per item: `search/get/add/del/set` + item name.
- The `post_field` wrapper usually equals the item name — **except
  http_server, whose wrapper is `httpserver`** (no underscore).
  (`addBase('httpserver', 'http_server')` in
  /usr/local/opnsense/mvc/app/controllers/OPNsense/Nginx/Api/SettingsController.php)

## Payload rules

1. **Form-encoded** (`application/x-www-form-urlencoded`), fields wrapped:
   `upstream_server[server]=192.168.5.11&upstream_server[port]=8061`.
   JSON bodies fail silently.
2. **Full-model validation**: every field of the item must be present, and
   select fields must be valid option values (e.g. `verify_client=off`,
   `proxy_intercept_errors=Inherit`, `matchtype=""` for prefix).
   Capture a complete template once from a known-good vhost:
   `GET .../searchhttpserver` (and the other three search endpoints)
   return all fields with stored values.
3. Response `{"result":"saved","uuid":"…"}`. Diagnostics:
   - `{"result":"failed"}` with **no** `validations` key → the `hasPost`
     gate: wrong action name or wrong field-wrapper name.
   - `{"result":"failed","validations":{"<wrapper>.<field>":"…"}}` → real
     field validation; fix the named field.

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

## After any change batch

Remind the user: **disable and re-enable nginx in the GUI** (Services →
Nginx) after each batch of vhost changes. A plain reload can silently fail
(e.g. `bind() :80 failed`) and keep serving the last clean start's config —
new vhosts then never match and requests fall through to the default server.

## Pitfalls

- Unexplained `{"result":"failed"}`: run a canary write with a known-good
  MCP tool (add + delete a firewall alias via `opn_add_alias`) — one call
  rules out auth/permissions and localizes the failure to the nginx
  controller before you read PHP.
- 404 `Endpoint not found` on `/api/nginx/…`: you used camelCase action
  names or the generic `/api/services/nginx/…` path — neither exists.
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
- Some backends are TLS upstreams (npmplus DB: `forward_scheme=https`; 3 of
  37 in the migration — crafty, frigate, nginx). Set the TLS fields on the
  upstream object; a TLS backend proxied as plain http breaks silently.
- The get-endpoints' wrapped shape (`{"location": {…}}`) differs from
  search rows (flat) — don't mix them.

## Verification

- Object graph: trace http_server.locations → location.upstream →
  upstream.serverentries → upstream_server.server:port per domain.
- Serve check: `curl -s -o /dev/null -w "%{http_code}" http://192.168.5.1/ -H "Host: <domain>"`
  → 302; same on `https://…:443` with `-k` → app's own status (200, or the
  app's 403 if trusted-proxies pending).
- Cert: `echo | openssl s_client -connect 192.168.5.1:443 -servername <domain> 2>/dev/null | openssl x509 -noout -subject -enddate`
- Persistence: `grep -c "<servername><domain><" /conf/config.xml` → 1.
