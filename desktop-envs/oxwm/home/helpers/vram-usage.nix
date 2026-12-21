{pkgs, ...}: let
  # VRAM usage for the bar: amdgpu sysfs, largest card wins (the R9700,
  # not the 512 MiB stub card0). Prints "used/total GB" for the shell block.
  vramUsage = pkgs.writeShellScriptBin "vram-usage" ''
    best_total=0; used=0; total=0
    for d in /sys/class/drm/card*/device; do
      [ -r "$d/mem_info_vram_total" ] || continue
      t=$(cat "$d/mem_info_vram_total")
      u=$(cat "$d/mem_info_vram_used" 2>/dev/null || echo 0)
      if [ "$t" -gt "$best_total" ]; then best_total=$t; used=$u; total=$t; fi
    done
    [ "$total" -gt 0 ] || exit 1
    awk -v u="$used" -v t="$total" 'BEGIN{printf "%.1f/%.1f GB", u/1073741824, t/1073741824}'
  '';
in {
  home.packages = [vramUsage]; # bar VRAM block (amdgpu sysfs)
}
