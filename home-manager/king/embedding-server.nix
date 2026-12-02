{ pkgs, ... }:

{
  # Standalone CPU embedding sidecar: Qwen3-Embedding-0.6B (Q8 GGUF) via
  # llama.cpp's OpenAI-compatible API on loopback:9931, published as
  # https://embed.bpf.onl through the reverse proxy. Serves the hermes
  # memory stack (mnemosyne, LCM-X).
  #
  # Deliberately NOT in the radiance fleet: the fleet's GPU models evict
  # each other for VRAM, and an embedding sidecar must never contend with
  # the primary model. CPU-only by design (zen4 ggml kernels).
  systemd.user.services.hermes-embedding = {
    Service = {
      ExecStart = ''
        ${pkgs.llama-cpp}/bin/llama-server
        --model /var/lib/ai-models/Qwen3-Embedding-0.6B-Q8.gguf
        --alias "qwen3-embedding"
        --embeddings
        --host 127.0.0.1
        --port 9931
        --ctx-size 8192
        --parallel 4
      '';
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
