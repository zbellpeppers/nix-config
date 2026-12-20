# Nix-wired extensions: in-repo dirs. The npm-named ones stay in
# pi/default.nix's settings.extensions (they need no path here).
# pi-subagents was removed 2026-12-11 (self-review went inline; archived
# at archive/pi-subagents).
{pkgs, ...}: let
  scopes = import ../skills/scopes.nix;
  # skill-scope ships index.ts + the mapping rendered from skills/scopes.nix
  # (single source — the skills lint checks the same tree↔scopes.nix pair).
  skillScope = pkgs.runCommand "skill-scope-bundle" {} ''
        mkdir -p $out
        cp ${./skill-scope}/index.ts $out/index.ts
        cat > $out/scopes.json <<'JSON'
    ${builtins.toJSON scopes}
    JSON
  '';
  # Embedder-backed extensions import the shared pipeline from
  # ./embed.ts, but each store copy is its own directory — bundle
  # index.ts + shared/embed.ts into one $out per extension.
  embedBundle = name:
    pkgs.runCommand "${name}-bundle" {} ''
      mkdir -p $out
      cp ${./${name}}/index.ts $out/index.ts
      cp ${./shared}/embed.ts $out/embed.ts
    '';
in [
  # in-repo: soul.md injected verbatim (replaces npm:pi-soul); the whole
  # dir is interpolated so soul.md lands beside index.ts in the store
  "${./soul}/index.ts"
  # in-repo: settle-time gates (self-review capture nudge + git-commit nudge,
  # folded 2026-12-12; capture turns excluded from the commit gate)
  "${./self-review}/index.ts"
  # in-repo: embedder-backed tool_search replacement (built-in BM25 disabled
  # via -builtin:tool-search in pi/default.nix) + call_tool dispatcher —
  # Design B frozen-prompt discovery: search returns schemas, dispatch runs
  # deferred/codemode tools via ctx.executeTool() without activation, so the
  # tool block never changes mid-session and radiance's prefix cache stays warm
  "${embedBundle "tool-search"}/index.ts"
  # in-repo: embedder-backed semantic skill discovery (direct exposure);
  # ranks the loadSkills catalog for the cwd, returns read-to-load pointers
  "${embedBundle "skill-search"}/index.ts"
  # in-repo: mem0-style turn preflight (memory + tool recall per message)
  "${embedBundle "auto-recall"}/index.ts"
  # in-repo: closes stale ai-memory pi sessions on new-session start
  "${./ai-memory-reaper}/index.ts"
  # vendored (verbatim stock, do not edit): rtk pi extension — rtk 1.3.0
  # `rtk init --agent pi --global` output (template byte-identical in 1.4.0);
  # rewrite-only bash compaction
  # (probe-verified 11/11 round-trip, recall sqlite recovers elided output).
  # Write-class commands excluded via ~/.config/rtk/config.toml [hooks]
  # exclude_commands (king/pi/default.nix).
  "${./rtk/rtk.ts}"
  # in-repo: per-cwd skill prompt pruning (direct∩scope stays in the prompt;
  # deferred skills stay catalog-visible via the context INDEX + skill_search)
  "${skillScope}/index.ts"
  # in-repo: format touched files in place after successful write/edit —
  # .nix → alejandra, .nu → nufmt, .py → ruff format (best-effort)
  "${./format-on-write}/index.ts"
  # in-repo: dunst desktop notification on agent_settled (pi-web + terminal)
  "${./desktop-notify}/index.ts"
]
