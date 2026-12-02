# unypkg/tree

Central recipe and dependency metadata tree for `unypkg`.

## Structure

- `recipes/<pkg>/recipe.sh` — declarative package build recipes consumed by `unypkg-build`
- `scripts/generate-index.sh` — generates `index/packages.json` from installed `/uny/pkg/*/*/meta/{rdep,bdep,tchain}` metadata
- `index/` — generated package metadata index
