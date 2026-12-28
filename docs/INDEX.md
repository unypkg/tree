# Docs Index — unypkg/tree

## Docs Map

| File | Scope / When to Read |
| :--- | :--- |
| [architecture.md](architecture.md) | End-to-end build & packaging lifecycle (`pollen` → `bloom` → `unyc` → `pollinate.sh` → split fruits → `harvest/*.idx` → `unypkg/fruits`). |
| [gardener.md](gardener.md) | Stateless Ready-Frontier scheduler (`tend/gardener.sh` + `gardener.yml`), stanza artifact contract, anti-loop failure guard, and token rules. |
| [harvest-format.md](harvest-format.md) | Exact K:V schemas and invariants for `harvest/pollen.idx`, `harvest/fresh-fruits.idx`, and `harvest/stored-fruits.idx`. |
| [recipe-conventions.md](recipe-conventions.md) | Writing and maintaining `bloom/<char>/<pkg>/pollen.sh` and `flower.sh` (`uny_bdeps`, `uny_latest_pkg_dir`, `$build_deps`, `INSTALL_SYMLINKS=1`, split rules). |

## Context Log (Reverse-Chronological)

- **2026-12-28** — Completed Phase 3 & 4 `/uny/nux/glibc` migration (`e1b834e`, `db0a576`): arch-aware loader & `glibc` exclusion in `tend/pollinate.sh`, `provides:`/`needs:` harvest metadata in `tend/harvest.py`, automatic SONAME `abi_break` detection with anti-loop guard in `tend/gardener.sh`, and 129/129 rebuild (`0 failed`, `0` false-positive `abi_break`, `93` `provides:`, `72` `needs:`). Also switched `fontconfig` 2.19.0 to meson with vendored wheel, fixed `libcap` `tag_filter` (`^refs/tags/libcap-...`), and added `libcap` `sys/capability.h` check in `tend/grow-fruit.sh`.
- **2026-12-26** — Promoted `libcap`, `libxcrypt`, `ncurses`, and `readline` into `bloom/` (129/129 green, zero external `uny_bdeps` exceptions remaining) and added all 4 (`:dev`) to `assortments/trunk.fruits`.
- **2026-12-26** — Removed temporary `find /uny/pkg/` `.la` bridge from `uny_stage_build_deps` in `tend/pollinate.sh` after full 125/125 rebuild on `trunk-2026.12-b49`.
- **2026-12-26** — Cut `UNY_AUTO_PAT` GitHub API usage by skipping already-harvested non-slotted runs (`fresh_max_t[bud] >= createdAt`) before `gh run download` in `tend/gardener.sh`, downloading `unypkg/root` bootstrap archives directly via `curl`, and avoiding `gh release list --limit 100` when `harvest/stored-fruits.idx` is present in `tend/grow-fruit.sh`.
- **2026-12-26** — Staged `share/aclocal` + exported `ACLOCAL_PATH` in `uny_stage_build_deps` (`tend/pollinate.sh`) and ensured `pkgconf:dev` in `tend/grow-fruit.sh` (fixes `PKG_CHECK_MODULES` / `pkg.m4` failures on `libnftnl`, `libnsl`, `procps`); matched `lib*expect*.so` for `tcl 9` in `bloom/e/expect/flower.sh`.
- **2026-12-26** — Systemic triage of 14 failed Wave 2 `Grow Fruit` runs: added `uny_sanitize_shebang` in `tend/pollinate.sh` + trunk repair in `tend/grow-fruit.sh` (fixes 10 stale `/uny/pkg/perl/5.44.0-6/bin/perl` shebang failures), required uploaded `unypkg-*.tar.*` asset when resolving `unypkg/root` bootstrap tags in `tend/grow-fruit.sh` (fixes 3 `trunk-2026.12-b34` upload-race failures), and dereferenced/repaired `/uny/pkg/*` symlinks in `archiving_source` / `uny_prepare_build` (fixes `util-linux` dangling `ltmain.sh` symlink).
- **2026-12-26** — Filtered pre-watermark (`createdAt < harvest/rebuild-after`) `Grow Fruit` runs before download and skipped stanzas already in `harvest/fresh-fruits.idx` or `harvest/stored-fruits.idx` (matching `H:` or `t >= incoming_t`) during `tend/gardener.sh --harvest`.
- **2026-12-26** — Dogfooded `rsign2` fruit from `unypkg/fruits` (SHA-256 verified against `harvest/fresh-fruits.idx`, `cargo install` fallback) in `gardener.yml`, and moved `ensure_latest_dev` outside `if [[ ${#uny_bdeps[@]} -gt 0 ]]` in `tend/grow-fruit.sh` so zero-bdep packages like `linux-api-headers` get `glibc:dev` / `gcc:dev` over `:lib`-only trunk dirs.
- **2026-12-26** — Replaced in-place `strip --strip-unneeded` in `tend/pollinate.sh` with `uny_atomic_strip` (temp file + atomic `mv -f`, or `ln -f` across `-samefile` siblings when `nlink > 1`) to fix `SIGBUS` / truncated `libsframe.so.3` during `grow-sapling` while preserving hardlinks.
- **2026-12-25** — Added stateless `harvest/rebuild-after` ISO-8601 UTC watermark for zero-diff full-tree rebuilds via `tend/gardener.sh` (compares against existing `fresh-fruits.idx` `t:` epoch, no schema changes).
- **2026-12-25** — Retired legacy `branches/` generated DAG (`branches.md`, `branches.svg`) and removed the `render-dag` auto-commit job from `.github/workflows/validate.yml` in favor of the live GitHub Pages DAG dashboard (`https://unypkg.github.io/tree/`).
- **2026-12-25** — Added zero-build static GitHub Pages DAG dashboard (`web/` using Cytoscape.js + ELK) deployed to `https://unypkg.github.io/tree/` by `gardener.yml` (`deploy-pages` job, job-level concurrency split), powered by `tend/gardener.sh --status-json`.
- **2026-12-28** — Updated `unypkg/root` trunk refresh dispatch references from `unypkg-root-grow-trunk.yml` to `3-grow-trunk.yaml`.
- **2026-12-25** — Completed full cutover to `gardener`: rewired `watch-upstream.yml` to dispatch `pack-pollen.yml` (whose `harvest/pollen.idx` push wakes `gardener.yml`), added one-way `assortments/trunk.fruits` → `3-grow-trunk.yaml` refresh hook in `tend/gardener.sh`, and removed `grow-tree.yml` callback from `unypkg/root`.
- **2026-12-24** — Added stateless Ready-Frontier scheduler (`tend/gardener.sh` + `.github/workflows/gardener.yml`) and decoupled `grow-fruit.yml` from direct git pushes by emitting `fruit-stanza-*` artifacts (`stanza.idx` + `meta.json`). `grow-tree.yml` remains manual-only (`workflow_dispatch`).

- **2026-12-23** — Pinned checked-out `harvest/fresh-fruits.idx` in `tend/grow-fruit.sh` with `_UNY_INDEX_REFRESHED=1` to prevent stale CDN overwrites during builds (`b3daac7`).
- **2026-12-23** — Followed `/uny/pkg/` symlink and deleted `.la` symlinks in `find` inside `tend/pollinate.sh` (`c49c20c`, `f86bdd5`, `cad410e`).
- **2026-12-23** — Replaced unsorted `/uny/pkg/<pkg>/*` globs across `bloom/` with `uny_latest_pkg_dir` (`7043dd7`).
- **2026-12-23** — Removed global `get_pkgconfig_paths` helper (`d7da092`) and legacy `LD_LIBRARY_PATH` glob hack (`fe794e6`).
- **2026-12-23** — Centralized `.la` cleanup inside `uny_finalize_pkg` in `tend/pollinate.sh` (`b5c756b`).
- **2026-12-23** — Preserved hardlinks in `tend/pollinate.sh` (`cp -al`, in-place `strip`, `dev:inode` dedup), added `INSTALL_SYMLINKS=1` in `bloom/g/git/flower.sh`, and switched `grow-fruit.yml` / `grow-tree.yml` to live checkout refs (`a53db44`).
- **2026-12-22** — Added `uny_sanitize_interp` / `uny_verify_interp` (skipping testdata ELF fixtures) and enforced `--disable-new-dtags` in gcc specs (`1d0d7b5`, `d7a2d99`, `3f4ee73`).
- **2026-12-22** — Added `tend/audit-rpath.sh` and `$ORIGIN`-only RPATH/RUNPATH sanitization & verification (`d6573a4`, `195ca56`, `eca2ee3`).
- **2026-12-19** — Added `assortments/lug.fruits` and `sort-lug.yml` / `sort-trunk.yml` assortment workflows (`1383437`, `c35f433`).
