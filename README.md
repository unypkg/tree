# unypkg/tree

Central recipe and harvest index for `unypkg`.

## Structure

- `recipes/<pkg>/recipe.sh` — declarative package build recipes consumed by `unypkg-build`
- `scripts/generate-index.sh` — generates/updates `harvest/fruits.json` from `/uny/pkg/*/*/meta/{rdep,bdep,tchain}` and split fruit `.sha256` metadata
- `harvest/fruits.json` — centralized latest package & dependency index consumed by `unyp`
- `.github/workflows/grow-fruit.yml` — builds any recipe in `recipes/<pkg>/recipe.sh`, publishes split `-dev`/`-doc`/runtime `.tar.zst` archives to `unypkg/fruits`, and updates `harvest/fruits.json`
