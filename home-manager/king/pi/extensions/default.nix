# Nix-wired extensions: in-repo dirs + the self-maintained pi-subagents
# package. The npm-named ones stay in pi/default.nix's settings.extensions
# (they need no path here).
{ pkgs, modules }:
[
  # in-repo: soul.md injected verbatim (replaces npm:pi-soul); the whole
  # dir is interpolated so soul.md lands beside index.ts in the store
  "${./soul}/index.ts"
  # in-repo: self-review nudge
  "${./self-review}/index.ts"
  # in-repo: commit nudge
  "${./git-commit-nudge}/index.ts"
  # in-repo: ephemeral scratch janitor (/disk-cleanup)
  "${./disk-cleanup}/index.ts"
  # in-repo: embedding-backed loader for deferred/codemode tools
  "${./semantic-tool-search}/index.ts"
  # in-repo: mem0-style turn preflight (memory + tool recall per message)
  "${./auto-recall}/index.ts"
  # in-repo: closes stale ai-memory pi sessions on new-session start
  "${./ai-memory-reaper}/index.ts"
  # self-maintained nix package (modules/pi-subagents) with the king
  # defer-wake-while-busy delivery fix; replaces the npm:pi-subagents
  # package so the patch survives reinstalls/updates
  "${pkgs.callPackage modules.pi-subagents { }}/lib/node_modules/pi-subagents"
]