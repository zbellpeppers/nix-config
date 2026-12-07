# ai-memory — long-term memory for pi (and any future agent on this box).
#
# One self-contained Rust binary as a hardened systemd service. It is NOT a
# pi extension from Nix: pi reaches it through the vendored extension
# `home-manager/king/pi/extensions/ai-memory-pi.ts` (lifecycle capture + HTTP
# MCP bridge), a nix-managed copy of what
#
#   ai-memory install-hooks --agent pi --apply
#
# generates; re-run that adhoc after ai-memory bumps, diff, and re-vendor
# (procedure in the file header). Pi auto-discovers extensions in
# ~/.pi/agent/extensions/. Loopback bind => no auth token needed.
#
# Local and private by design: loopback bind, no cloud, and both the LLM
# (consolidation) and the embedder point at this box's own AI stack — radiance
# vLLM + the llama.cpp embedding sidecar.
{ ... }:
{
  services.ai-memory = {
    enable = true;

    # Dedicated system user (module default: `ai-memory`, createUser=true).
    # ProtectHome is a non-issue here: the module sets the user's home to the
    # data dir (/var/lib/ai-memory), outside ProtectHome's masked paths
    # (/home, /root, /run/user), so systemd's HOME=<dataDir> stays readable
    # inside the sandbox and libgit2 sees "no global .gitconfig" instead of
    # crashing on an inaccessible one (the failure mode that broke the older
    # User=zachary arrangement, where HOME=/home/zachary was masked).
    # Do NOT point home at /var/lib/ai-models — that's the llama.cpp GGUF
    # model directory.

    # Loopback only — single-user box, never exposed to the LAN.
    bind = "127.0.0.1";
    # Built-in web UI at /web (also mounts /api/v1) so the wiki pages and
    # captured observations are browsable at http://127.0.0.1:49374/web.
    # Same loopback + tokenless exposure as the MCP endpoint itself — no
    # new attack surface on a single-user box.
    enableWeb = true;
    # dataDir stays the module default (/var/lib/ai-memory, a StateDirectory),
    # so the wiki + index survive rebuilds and are never in the nix store.

    settings = {
      log_level = "info";

      # LLM consolidation / auto-improve via the local radiance engine
      # (OpenAI-compatible). No api key file: radiance serves loopback with no
      # auth, and the old agenix key file was mode 400 (zachary-only) — the
      # service user could not read it, so every scheduled LLM call died with
      # class=auth.
      llm_provider = "openai-compat";
      llm_model = "qwen";
      llm_base_url = "http://127.0.0.1:8000/v1";
      # Suppress the thinking pass (sent as chat_template_kwargs
      # {"enable_thinking": false}, which radiance accepts) so structured
      # consolidation JSON is not truncated mid-payload.
      llm_compat_disable_thinking = true;
      # Consolidation runs ~100k tokens in / up to 32k out; at radiance decode
      # speeds that brushes the 300 s default timeout.
      llm_timeout_secs = 900;
      # radiance caps in-flight requests at max-num-seqs (2) and the card is
      # shared with the interactive agent — keep background LLM work small.
      llm_max_concurrent = 2;
      llm_max_background_per_project = 1;

      # Sleep-time "dream" pass: rewrites/merges cold page clusters while the
      # operator is idle (cancelled the moment activity returns). Opt-in, off
      # by default; pin it to radiance qwen explicitly so it can never drift to
      # another provider if the global LLM settings change.
      dream = {
        enabled = true;
        # All tuning knobs stay at their conservative defaults (hourly idle
        # check, DBSCAN floors, bounded clusters per run).
      };
      llm.dream = {
        provider = "openai-compat";
        model = "qwen";
        base_url = "http://127.0.0.1:8000/v1";
      };

      # Hybrid-retrieval embeddings via the local llama.cpp sidecar
      # (Qwen3-Embedding-0.6B, 1024-dim) — the same endpoint Zed's AI uses.
      embedding_provider = "openai-compat";
      embedding_model = "qwen3-embedding";
      embedding_base_url = "http://127.0.0.1:9931/v1";
      embedding_dim = 1024;
    };
  };
}
