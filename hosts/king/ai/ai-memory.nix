# ai-memory — long-term memory for hermes (and any future agent on this box).
#
# One self-contained Rust binary as a hardened systemd service. It is NOT a
# hermes plugin or venv package: hermes reaches it over two wires declared in
# the hermes section —
#   * lifecycle hooks (session capture + handoff injection) -> settings.nix
#   * an MCP server entry (memory_query, memory_consolidate, ...)  -> mcp.nix
# plus routing skills under hermes/skills/. See the hermes-config skill.
#
# Local and private by design: loopback bind, no cloud, and both the LLM
# (consolidation) and the embedder point at this box's own AI stack — radiance
# vLLM + the llama.cpp embedding sidecar, the same engines pi's memory uses.
{ config, lib, ... }:
{
  services.ai-memory = {
    enable = true;

    # Run as zachary rather than the module's dedicated `ai-memory` user.
    # hermes' mcp-bridge and lifecycle hooks run as zachary and read the
    # bearer token the server writes to <dataDir>/auth-tokens/default; keeping
    # them the same user makes that read work with no cross-user token copy.
    # Every other hardening the module applies (ProtectSystem=strict,
    # ProtectHome, UMask=0077, CapabilityBoundingSet=[], NoNewPrivileges, ...)
    # is untouched.
    user = "zachary";
    # The module creates its dedicated `ai-memory` group only when createUser
    # is true; running as an existing account means pointing `group` at one
    # that exists. zachary's primary group is "users" (GID 100).
    group = "users";
    createUser = false;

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

      # LLM consolidation / auto-improve via the local radiance vLLM
      # (OpenAI-compatible). The key is read at runtime from the existing
      # radiance agenix file — llm_api_key_file holds a PATH, never the secret,
      # so nothing lands in the nix store and no new secret is needed.
      llm_provider = "openai-compat";
      llm_model = "qwen";
      llm_base_url = "http://127.0.0.1:8000/v1";
      llm_api_key_file = "/run/agenix/radiance_api_key";
      # radiance serves a Qwen-class model on vLLM; suppress the thinking pass
      # so structured consolidation JSON is not truncated mid-payload.
      llm_compat_disable_thinking = true;

      # Hybrid-retrieval embeddings via the local llama.cpp sidecar
      # (Qwen3-Embedding-0.6B, 1024-dim) — the same endpoint pi's memory uses.
      embedding_provider = "openai-compat";
      embedding_model = "qwen3-embedding";
      embedding_base_url = "http://127.0.0.1:9931/v1";
      embedding_dim = 1024;
    };
  };

  # v3.7.3 crash loop (2026-12-06): the wiki's git layer opens libgit2's
  # global config at $HOME/.gitconfig at startup. User=zachary makes
  # systemd set HOME=/home/zachary from the user database, ProtectHome=true
  # hides /home, and the stat fails fatally before the server binds.
  # Repoint HOME at the state directory — accessible and writable under the
  # sandbox — so libgit2 sees "no global config" instead of "inaccessible".
  systemd.services.ai-memory.serviceConfig.Environment = [
    "HOME=/var/lib/ai-memory"
  ];
}
