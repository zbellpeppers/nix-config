# ai-memory — long-term memory for pi (and any agent on this box).
#
# One self-contained Rust binary as a hardened systemd service. Pi
# reaches it through the generated hook extension
# (home-manager/king/pi/default.nix), which home-manager GENERATES AT
# BUILD TIME from the flake input's own installer — every ai-memory bump
# regenerates it, no manual re-vendoring. Binds the LAN (firewall-scoped)
# behind a root bearer so other harnesses can reach it; pi authenticates
# with a user-scoped aim_ key (agenix ai_memory_pi_key →
# ~/.local/share/ai-memory/auth-token), so its writes attribute to
# zachary and root-tier endpoints stay closed to it.
#
# Still no cloud: both the LLM (consolidation) and the embedder point at this
# box's own AI stack — radiance vLLM + the llama.cpp embedding sidecar.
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

    # LAN-exposed so other harnesses can reach the MCP endpoint; the NixOS
    # firewall scopes 49374 to 192.168.5.0/24 (hosts/king/network). A root
    # bearer is mandatory for any non-loopback bind (module assertion) — the
    # service reads it from agenix ai_memory_env, sealed root-only (emergencies
    # via sudo). pi authenticates with a user-scoped aim_ key (agenix
    # ai_memory_pi_key → ~/.local/share/ai-memory/auth-token).
    bind = "0.0.0.0";
    ageSecret = "ai_memory_env";
    # Built-in web UI at /web (also mounts /api/v1), now login-gated by the
    # same root bearer; LAN-reachable only where the firewall allows 49374.
    enableWeb = true;
    # dataDir stays the module default (/var/lib/ai-memory, a StateDirectory),
    # so the wiki + index survive rebuilds and are never in the nix store.

    settings = {
      log_level = "info";

      # DNS-rebinding defence. Setting this REPLACES the loopback-only Rust
      # default, so loopback stays in the list (pi + local curl) alongside the
      # public vhost and king's LAN IP for direct :49374 access.
      allowed_hosts = [
        "localhost"
        "127.0.0.1"
        "::1"
        "aimemory.bpf.onl"
        "192.168.5.30"
      ];

      # Household privacy policy: new projects are restricted by default
      # (root + creator + explicit grantees only). Existing projects keep
      # their mode — restrict those with `ai-memory project access --mode
      # restricted`. Note: root always sees everything; this is day-to-day
      # lane separation, not a guarantee against the operator.
      auth.new_projects_restricted = true;

      # Server-side idle auto-end: sessions with no activity for 3 h (crashed
      # harness, closed terminal) get the full SessionEnd effects — summary
      # page + consolidation job, never a handoff — from the maintenance tick
      # (every 15 min, ≤25 sessions/tick, active managed runs excluded), so
      # they stop showing up as still-active in briefings/handoff notices.
      sessions.idle_end_after_hours = 3;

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

      # Capture the assistant's final-turn excerpt (double opt-in: this +
      # --capture-assistant on the generated pi extension) so episodic pages
      # store answers, not just questions. Bounded by assistant_excerpt_max_bytes.
      capture_assistant = true;
      # LLM-rewrite session pages at SessionEnd instead of leaving the M3
      # no-LLM heuristic stub (metadata counts only).
      consolidate_on_session_end = true;

      # Decay maintenance: compact cold episodic stubs to abstract+keep-tokens
      # and collapse near-duplicate cold clusters (e.g. repeated-question
      # sessions) instead of letting stubs sit at full length until eviction.
      decay = {
        compact_cold_episodic = true;
        dedup_cold_clusters = true;
        # Expire raw hook captures 30 days after the fact — but only for
        # sessions whose summary page is still live (the sweep's prune pass
        # runs last; captures whose page was evicted first are kept as the
        # only copy). Applied by the daily forget sweep
        # (forget_sweep_interval_secs, default 86400). Restic snapshots of
        # /var/lib/ai-memory are the longer-tail safety net.
        observation_retention_days = 30;
      };

      # Sleep-time "dream" pass: rewrites/merges cold page clusters while the
      # operator is idle (cancelled the moment activity returns). Opt-in, off
      # by default; pin it to radiance qwen explicitly so it can never drift to
      # another provider if the global LLM settings change.
      dream = {
        enabled = true;
        interval_secs = 3600;
        # 16 clusters/run (default 8): runs only fire while the box is idle,
        # so the wider fan-out costs nothing interactive; the LLM stays polite
        # via llm_max_background_per_project = 1.
        max_clusters_per_run = 16;
        # DBSCAN floors stay at conservative defaults: eps is the
        # accuracy-vs-compaction dial, deliberately tight upstream.
      };
      llm.dream = {
        provider = "openai-compat";
        model = "qwen";
        base_url = "http://127.0.0.1:8000/v1";
      };

      # Hybrid-retrieval embeddings via radiance's nemotron-35-embed-1b entry
      # (Nemotron-3.5-Embed-1B, 2048-dim native, self-converted bf16 container).
      # The bearer radiance's api-key-env wants arrives as LLM_API_KEY +
      # EMBEDDING_API_KEY in ai_memory_env (same value as the container's
      # RADIANCE_API_KEY); openai-compat reads both from the ambient env.
      # Prefixes are the model card's retrieval markers; the radiance nemotron35
      # adapter renders them in the same flat form ("query: …" / "passage: …")
      # it builds from a system message, so raw prepending is equivalent.
      embedding_provider = "openai-compat";
      embedding_model = "nemotron-35-embed-1b";
      embedding_base_url = "http://127.0.0.1:8000/v1";
      embedding_dim = 2048;
      embedding_query_prefix = "query: ";
      embedding_document_prefix = "passage: ";
    };
  };
}
