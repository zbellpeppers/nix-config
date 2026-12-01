# Verifying a Zed language server over the LSP protocol

Use when a freshly-built Zed LSP shows no diagnostics and you need to tell a
server bug apart from an editor-launch problem (binary not on the GUI PATH, Zed
not restarted after activation, language not associated). The server runs on
stdio by default; drive it with a minimal JSON-RPC 2.0 client.

## Why not trust the editor
A green `nix build` proves the server compiles and its entry point runs, not that
it starts, registers features, or reports diagnostics. Editor symptoms (no
diagnostics) are usually launch issues, so confirm server behavior directly before
touching editor config.

## Message framing
LSP is JSON-RPC 2.0 over stdio with HTTP-style framing: `Content-Length: <n>\r\n\r\n<json>`.
- The server writes a `Protocol-Version: 2.0\n` banner first; read it before sending.
- Responses carry the request `id`; notifications have neither `id` nor `result`.
- `window/logMessage` notifications interleave with real responses; skip them when
  locating the `initialize` reply (the frame with `id==1` and a `result` key).

## Minimal Python client (stdio; use select, not settimeout)
Pipes do not support settimeout, so use os.set_blocking + select.
```python
import json, subprocess, os, time, select
p = subprocess.Popen(["/path/to/server"], stdin=PIPE, stdout=PIPE, stderr=PIPE)
os.set_blocking(p.stdout.fileno(), False)
def read_frame(timeout):
    data=b""; start=time.time()
    while time.time()-start<timeout:
        r,_,_ = select.select([p.stdout],[],[],0.2)
        if p.stdout in r:
            c=p.stdout.read()
            if not c: return "EOF"
            data+=c
            i=data.find(b"\r\n\r\n")
            if i!=-1:
                hdr=dict(l.split(":") for l in data[:i].decode().split("\r\n"))
                n=int(hdr["content-length"])
                return json.loads(data[i+4:i+4+n])
    return None
def send(obj):
    b=json.dumps(obj).encode()
    p.stdin.write(b"Content-Length: %d\r\n\r\n"%len(b)+b); p.stdin.flush()
send({"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":os.getpid(),
     "rootUri":None,"capabilities":{},"initializationOptions":{}}})
# loop read_frame until a frame with id==1 and a result key -> inspect capabilities
send({"jsonrpc":"2.0","method":"initialized","params":{}})
send({"jsonrpc":"2.0","method":"textDocument/didOpen",
      "params":{"textDocument":{"uri":"file:///t.xsh","languageId":"xonsh",
      "version":1,"text":"x = = 1\n"}}})
# a diagnostic arrives as method == "textDocument/publishDiagnostics"
```
Run against the nix path: `PYTHONPATH=<store>/site-packages python3 client.py`, or
`nix-build ... -o /tmp/lsp` then pipe `/tmp/lsp/bin/<server>` to the client.

## Reading the result
- capabilities empty or no `textDocumentSync` -> features not registered; the
  server cannot work regardless of editor (see the pygls note below).
- `textDocument/publishDiagnostics` with a diagnostic at the error location ->
  server is healthy; the editor issue is launch. Restart Zed after activation and
  confirm the binary is on the GUI PATH (`/etc/profiles/per-user/<user>/bin` on
  NixOS), not just a login shell.

## pygls feature-keying pitfall
pygls keys each handler by the exact string passed to `@server.feature(...)` and
matches incoming requests against that key. Modern lsprotocol exposes method codes
as strings (`types.TEXT_DOCUMENT_DID_OPEN == "textDocument/didOpen"`), so the server
must pass the qualified name and a test client must send the same one. Bare
`didOpen` / `publishDiagnostics` (missing the `textDocument/` prefix) read as
unknown and are silently dropped — the common cause of a false "no diagnostics"
when the server is actually fine.

## Editor-side checklist (only after the server is proven healthy)
- Binary resolves on the PATH Zed uses; GUI env may differ from the login shell.
  - NixOS + home-manager fix: `programs.zed-editor.extraPackages = [ <lsp-pkg> ]` — it wraps the zed binary (`bin/zeditor`) with `--suffix PATH : <binpath>`, so the LSP is found however Zed is launched. Verify the wrapper script contains the LSP's store bin dir, then `agent-nix-rebuild build`, user activates (`./rebuild.xsh`), and Zed is fully quit and relaunched (it caches its env from first launch).
- Zed fully restarted after the extension + LSP were activated (`./rebuild.xsh`).
- `extension.toml` `[language_servers.<id>]` names the binary and `language` matches
  `languages/<name>/config.toml` `name`; file matches via `path_suffixes`.
- "Zed: Show Language Server Output" shows whether the server started.
