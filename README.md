# unypkg/tree

> *Branches, bloom, pollen, and the harvest index.*

`unypkg/tree` holds the package recipes (**bloom**: online `pollen.sh` + offline `flower.sh`), shared tending and DAG tooling (**tend**), generated dependency graphs (**branches**), and the **harvest** indices for the `unypkg` ecosystem—growing on top of [unypkg/root](https://github.com/unypkg/root), storing vendored source archives in [unypkg/pollen](https://github.com/unypkg/pollen), and publishing compiled packages to [unypkg/fruits](https://github.com/unypkg/fruits).

## Structure

- **`bloom/<char>/<pkg>/`**: Split package recipes:
  - `pollen.sh` (online): source acquisition, optional `uny_mirror_repo` / `uny_mirror_upstream` / `pkg_mirror()`, and full vendoring (`uny_fetch_deps`).
  - `flower.sh` (offline): build, split, and packaging (`uny_bdeps`, `uny_rdeps`, `uny_lib_splits`, `pkg_build()`).
  - Slotted series live under `<series>/pollen.sh` + `<series>/flower.sh` (such as `openssl/3.5`, `php/7.4`, `8.4`, `8.5`).
- **`branches/`**: Generated DAG outputs ([branches/branches.md](branches/branches.md), [branches/branches.svg](branches/branches.svg)).
- **`tend/pollinate.sh`**: Shared build, source-fetch, dependency-staging, ELF verification, and split-fruit packing library.
- **`tend/pack-pollen.sh` & `tend/fetch-pollen.sh`**: Packs deterministic, fully vendored `<pkg>-<ver>-pollen.tar.zst` archives into `unypkg/pollen`, signs `harvest/pollen.idx`, and verifies pollen tarballs for offline builds.
- **`tend/sync-unysrc.sh`**: Selectively mirrors flaky/Savannah/GNU upstreams declared in `pollen.sh` into the `unysrc` GitHub organization.
- **`tend/grow-fruit.sh`**: Bootstraps `/uny` from `trunk`, executes `flower.sh` offline inside `unyc`, verifies ELFs, splits `run` / `-dev` / `-doc` / `-src` archives, and publishes to `unypkg/fruits`.
- **`tend/branches.py` & `tend/plan-tree.py`**: Computes topological build tiers, downstream rebuild cones, and batched workflow matrices.
- **`tend/harvest.py` & `tend/prune-fruits.py`**: Updates `harvest/fresh-fruits.idx` (latest per package/series) and `harvest/stored-fruits.idx` (full history), and prunes superseded revisions.
- **`tend/watch-upstream.py`**: Polls upstream git tags and commit hashes using each package's `pollen.sh`.

## Workflows

- **Pack Pollen** (`pack-pollen.yml`): Packs deterministic vendored source tarballs into `unypkg/pollen` and signs `harvest/pollen.idx.minisig`.
- **Sync unysrc Mirrors** (`sync-unysrc.yml`): Daily mirror sync for `pollen.sh` entries declaring `uny_mirror_repo`.
- **Grow Fruit** (`grow-fruit.yml`): Runs a pollen-first `fetch` → offline `grow` → `harvest` pipeline for any single package or multi-series directory.
- **Growing all Fruit on the Tree** (`grow-tree.yml`): Builds missing, full, or downstream package cones tier by tier across the dependency DAG (default `UNY_POLLEN_STRICT=yes`).
- **Watch Upstream Versions** (`watch-upstream.yml`): Runs every 6 hours to detect new upstream versions or commit changes and trigger downstream rebuilds.
- **Validate** (`validate.yml`): Enforces strict `pollen.sh` / `flower.sh` schema across `bloom/`, lints `tend/` scripts, validates `assortments/*.fruits`, and renders [branches/branches.md](branches/branches.md).

## Ecosystem

- **[unypkg/root](https://github.com/unypkg/root)** — *the roots*: bootstrap toolchain and `/uny` base rootfs (`seedling`, `sapling`, `trunk`).
- **[unypkg/tree](https://github.com/unypkg/tree)** — *the branches & bloom*: split package recipes, build tooling, and signed harvest/pollen indices.
- **[unypkg/pollen](https://github.com/unypkg/pollen)** — *the pollen*: immutable, reproducible vendored source tarballs.
- **[unypkg/fruits](https://github.com/unypkg/fruits)** — *the harvest*: centralized split `.tar.zst` binary packages.
- **[unypkg/unypkg](https://github.com/unypkg/unypkg)** — *the gardener*: `unyp` and `unyc`.
