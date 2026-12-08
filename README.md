# unypkg/tree

> *Branches, buds, and the harvest index.*

`unypkg/tree` holds the package recipes (**buds**), shared tending and DAG tooling (**tend**), and the **harvest** indices for the `unypkg` ecosystem—growing on top of [unypkg/root](https://github.com/unypkg/root) and publishing compiled packages to [unypkg/fruits](https://github.com/unypkg/fruits).

## Structure

- **`buds/<char>/<pkg>/`**: Package recipes (`bud.sh`) and optional version-series overrides (such as PHP 7.4, 8.4, and 8.5).
- **`tend/pollinate.sh`**: Shared build, source-fetch, dependency-staging, ELF verification, and split-fruit packing library.
- **`tend/fetch-bud.sh` & `tend/grow-fruit.sh`**: Pre-fetches sources per series, bootstraps `/uny` from `trunk`, builds inside `unyc`, verifies ELFs, splits `run` / `-dev` / `-doc` / `-src` archives, and publishes to `unypkg/fruits`.
- **`tend/branches.py` & `tend/plan-tree.py`**: Computes topological build tiers, downstream rebuild cones, and batched workflow matrices.
- **`tend/harvest.py` & `tend/prune-fruits.py`**: Updates `harvest/fresh-fruits.idx` (latest per package/series) and `harvest/stored-fruits.idx` (full history), and prunes superseded revisions.
- **`tend/watch-upstream.py`**: Polls upstream git tags and commit hashes using each bud's own fetch logic.

## Workflows

- **Grow Fruit** (`grow-fruit.yml`): Runs a three-stage `fetch` → parallel `grow` → `harvest` pipeline for any single bud or multi-series directory.
- **Growing all Fruit on the Tree** (`grow-tree.yml`): Builds missing, full, or downstream package cones tier by tier across the dependency DAG.
- **Watch Upstream Versions** (`watch-upstream.yml`): Runs every 6 hours to detect new upstream versions or commit changes and trigger downstream rebuilds.
- **Validate** (`validate.yml`): Lints all shell and Python scripts across `buds/` and `tend/`, and renders the left-to-right dependency graph to [docs/tree.md](docs/tree.md).

## Ecosystem

- **[unypkg/root](https://github.com/unypkg/root)** — *the roots*: bootstrap toolchain and `/uny` base rootfs (`seedling`, `sapling`, `trunk`).
- **[unypkg/tree](https://github.com/unypkg/tree)** — *the branches & buds*: package recipes, build tooling, and harvest indices.
- **[unypkg/fruits](https://github.com/unypkg/fruits)** — *the harvest*: centralized split `.tar.zst` binary packages.
- **[unypkg/unypkg](https://github.com/unypkg/unypkg)** — *the gardener*: `unyp` and `unyc`.
