# Fleet YAML key reference (source-verified)

Verified against `core/fleet/config.cpp` / `core/fleet/config.h` / `core/fleet/fleet.cpp` on the main branch; re-check there if the image is updated.

## `park` — a mapping, not a scalar

```yaml
park:
  vram: none | statics | <MiB>    # default none
  ram: required | allowed | never # default allowed
  restore: auto | full | live     # default auto
```

- `ram: never` is the way to express "unload": victim selection skips parking and unloads instead (`fleet.cpp`: `park.ram != Ram::Never ? park(...) : -1`; the idle-TTL path unloads directly when `Ram::Never`).
- `vram:` controls what stays on the card while parked (none / statics tensors / first-N-MiB of the first-use order).
- `restore:` is how a parked model comes back (full read-in first, live = serve while reading in place, auto = full except one-step models that lack room).

## Key scopes

- Fleet keys accepted per model and in `defaults:` (kModelFleetKeys): `aliases`, `pool`, `priority`, `pin`, `ttl`, `flex`, `park`, `cards`.
- `defaults:` is the base layer; a model's own keys override it (`build_model`).

## Validation

`radiance --config FILE --check` reads and validates the file and prints what it configures, serving nothing — the standard pre-deploy check for any fleet edit.
