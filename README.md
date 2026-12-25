# unypkg/tree

> _Branches, bloom, pollen, and the harvest index._

`unypkg/tree` holds split package recipes (**bloom**: online `pollen.sh` + offline `flower.sh`), shared tending and DAG tooling (**tend**), package **assortments**, generated dependency graphs (**branches**), and signed **harvest** indices for `unypkg`—building on [unypkg/root](https://github.com/unypkg/root), storing vendored sources in [unypkg/pollen](https://github.com/unypkg/pollen), and publishing compiled packages to [unypkg/fruits](https://github.com/unypkg/fruits).

## Structure

- **`bloom/<char>/<pkg>/`**: Split package recipes:
    - `pollen.sh` (online): source acquisition, optional `uny_mirror_repo` / `uny_mirror_upstream` / `pkg_mirror()`, and full vendoring (`uny_fetch_deps`).
    - `flower.sh` (offline): build, split, and packaging (`uny_bdeps`, `uny_rdeps`, `uny_lib_splits`, `pkg_build()`).
    - Slotted series live under `<series>/pollen.sh` + `<series>/flower.sh` (e.g., `openssl/3.5`, `php/7.4`, `8.4`, `8.5`).
- **`assortments/`**: Curated package lists (`trunk.fruits`, `lug.fruits`) validated via `tend/lib-assortment.sh`.
- **`branches/`**: Generated DAG outputs ([branches/branches.md](branches/branches.md), [branches/branches.svg](branches/branches.svg)).
- **`harvest/`**: Signed K:V indices (`pollen.idx`, `fresh-fruits.idx`, `stored-fruits.idx`) and `.minisig` signatures.
- **`tend/`**: Shared build, verification, and DAG scripts:
    - `pollinate.sh`: Staged build dependencies (`uny_stage_build_deps`), `DT_RPATH` (`$ORIGIN`) & `PT_INTERP` sanitization/verification (`uny_verify_rpath`, `uny_verify_interp`), centralized `.la` cleanup in `uny_finalize_pkg`, hardlink preservation (`cp -al`, in-place `strip`, `dev:inode` dedup), `uny_latest_pkg_dir` lookup, and split-fruit packing (`uny_pack_split_fruits`).
    - `pack-pollen.sh` & `fetch-pollen.sh`: Packs deterministic vendored `<pkg>-<ver>-pollen.tar.zst` archives into `unypkg/pollen`, signs `harvest/pollen.idx`, and verifies pollen tarballs for offline builds.
    - `grow-fruit.sh`: Bootstraps `/uny` from `trunk`, seeds `/uny/cache` from the checked-out `harvest/` index (preventing stale CDN overwrites), runs `flower.sh` offline inside `unyc`, verifies ELFs, splits fruits, and publishes to `unypkg/fruits`.
    - `gardener.sh`: Stateless Ready-Frontier scheduler and serialized harvest manager (reads `uny_bdeps` from `bloom/`, harvests `fruit-stanza-*` artifacts atomically, and dispatches independent `grow-fruit.yml` runs).
    - `audit-rpath.sh`, `audit-harvest.sh`, `check-abi.py`, `test-clean-root.sh`: Auditing and clean-root verification helpers.
    - `branches.py`, `plan-tree.py`: Computes topological build tiers, downstream cones, and batched workflow matrices.
    - `harvest.py`, `prune-fruits.py`: Updates `harvest/fresh-fruits.idx` and `harvest/stored-fruits.idx`, and prunes superseded revisions.
    - `sync-unysrc.sh`, `watch-upstream.py`: Mirrors flaky upstreams into `unysrc` and polls upstream versions/commits.

## Workflows

- **Pack Pollen** (`pack-pollen.yml`): Packs deterministic vendored source tarballs into `unypkg/pollen` and signs `harvest/pollen.idx.minisig`.
- **Sync unysrc Mirrors** (`sync-unysrc.yml`): Daily mirror sync for `pollen.sh` entries declaring `uny_mirror_repo`.
- **Grow Fruit** (`grow-fruit.yml`): Pollen-first `fetch` → offline `grow` pipeline using live branch checkouts (`github.ref_name || github.sha`). Uploads release assets to `unypkg/fruits` and emits a `fruit-stanza-*` artifact (no direct git pushes to `main`).
- **Gardener** (`gardener.yml`): Concurrency-1 Ready-Frontier scheduler and serialized harvester (triggered by `push`, `Grow Fruit` `workflow_run`, `*/15 * * * *` schedule, or manual dispatch). Merges `fruit-stanza-*` artifacts into `harvest/fresh-fruits.idx` / `stored-fruits.idx`, dispatches ready `grow-fruit.yml` runs, and deploys the live [Build Tree Dashboard](https://unypkg.github.io/tree/).
- **Growing all Fruit on the Tree** (`grow-tree.yml`): Legacy manual (`workflow_dispatch`) tiered DAG builder.
- **Sort Assortments** (`sort-trunk.yml`, `sort-lug.yml`): Sorts and updates `assortments/trunk.fruits` and `assortments/lug.fruits`.
- **Watch Upstream Versions** (`watch-upstream.yml`): Polls upstream git tags and commit hashes and dispatches `pack-pollen.yml` (whose `harvest/pollen.idx` update wakes `gardener.yml`).
- **Test Clean Root** (`test-clean-root.yml`): Verifies signed index (`UNY_REQUIRE_SIG=1`) and clean-root installs.
- **Validate** (`validate.yml`): Lints `bloom/` and `tend/` scripts, enforces strict `pollen.sh` / `flower.sh` split, validates `harvest/pollen.idx` K:V schema and `assortments/*.fruits`, and renders [branches/branches.md](branches/branches.md).

## Documentation

For repository rules, architecture, harvest index schemas, and recipe conventions, see [AGENTS.md](AGENTS.md) and [docs/INDEX.md](docs/INDEX.md).

## Ecosystem

| Repository                                            | Role                                                                                                                    |
| :---------------------------------------------------- | :---------------------------------------------------------------------------------------------------------------------- |
| [`unypkg/root`](https://github.com/unypkg/root)       | _The roots_: bootstrap toolchain and `/uny` base rootfs (`seedling`, `sapling`, `trunk`).                               |
| [`unypkg/tree`](https://github.com/unypkg/tree)       | _The branches & bloom_: split package recipes (`bloom/`), build/DAG tooling (`tend/`), and signed indices (`harvest/`). |
| [`unypkg/pollen`](https://github.com/unypkg/pollen)   | _The pollen_: immutable, reproducible vendored source tarballs (GitHub Releases archive).                               |
| [`unypkg/fruits`](https://github.com/unypkg/fruits)   | _The harvest_: centralized, immutable split `.tar.zst` binary packages and `.sha256` checksums.                         |
| [`unypkg/unypkg`](https://github.com/unypkg/unypkg)   | _The gardener_: pure POSIX `sh` package manager (`unyp`) and chroot runner (`unyc`).                                    |
| [`unypkg/.github`](https://github.com/unypkg/.github) | _Org profile_: GitHub organization banner and profile README.                                                           |
