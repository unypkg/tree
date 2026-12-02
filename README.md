# unypkg/tree

Central bud recipes and harvest index for `unypkg`.

## Structure
- `buds/<pkg>/bud.sh` — declarative package build recipes consumed by `unypkg-build`
- `tend/harvest.py` — generates/updates `harvest/fruits.json` from `/uny/pkg/*/*/meta/{rdep,bdep,tchain}` and split fruit `.sha256` metadata
- `harvest/fruits.json` — centralized package & dependency index consumed by `unyp`
- `.github/workflows/grow-fruit.yml` — builds any bud in `buds/<pkg>/bud.sh`, publishes split `-dev`/`-doc`/runtime `.tar.zst` archives to `unypkg/fruits`, and updates `harvest/fruits.json`
