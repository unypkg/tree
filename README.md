# unypkg/tree

Central bud recipes and harvest index for `unypkg`.

## Structure
- `buds/<pkg>/bud.sh` — package build recipe (or shared base for parallel series)
- `buds/<pkg>/<series>.sh` — parallel version series sourcing `bud.sh` (e.g. `buds/php/8.4.sh`, `buds/php/7.4.sh`)
- `tend/pollinate.sh` — shared build, source-fetch, dependency-staging, ELF-finalization, and fruit-splitting library
- `tend/grow-fruit.sh` — builds a bud inside `unyc`, verifies ELFs, splits runtime/`-dev`/`-doc` fruits, and publishes to `unypkg/fruits`
- `tend/harvest.py` — generates/updates `harvest/fruits.idx` from `/uny/pkg/*/*/meta/{rdep,bdep,tchain}` and split fruit `.sha256` metadata
- `harvest/fruits.idx` — `APKINDEX`-style `K:V` index parsed directly by `unyp` (BusyBox `ash` + `awk`)
- `.github/workflows/grow-fruit.yml` — builds `bud` targets (`zstd`, `php/8.4`, or `php` for all series), publishes split `-dev`/`-doc`/runtime `.tar.zst` archives to `unypkg/fruits`, and updates `harvest/fruits.idx`
