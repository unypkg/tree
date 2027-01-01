# AGENTS.md — unypkg/tree

## Purpose & Boundaries
- **Owns:** Split package recipes (`bloom/<char>/<pkg>/`), build/packaging/DAG tooling (`tend/`), package assortments (`assortments/*.fruits`), static DAG dashboard (`web/`), signed indices (`harvest/`), and CI build workflows (`.github/workflows/`).
- **Does NOT own:** Bootstrap rootfs (`unypkg/root`), vendored source releases (`unypkg/pollen`), binary fruit releases (`unypkg/fruits`), or the runtime package manager CLI (`unypkg/unypkg`).

## Engineering Philosophy
- KISS: lean Bash/Python scripts, no speculative abstractions, no unbuilt tooling documented as live.
- Ground truth only: keep docs, workflows, and scripts aligned with what actually exists on `main`.

## Mandatory Verification Commands
Run before committing changes to scripts or recipes:
```bash
shopt -s globstar nullglob
bash -n bloom/**/*.sh tend/*.sh
shellcheck -S warning bloom/**/*.sh tend/*.sh
python3 -m py_compile tend/*.py
```
For full CI parity (schema checks for `bloom/`, `harvest/pollen.idx`, and `assortments/*.fruits`), mirror `.github/workflows/validate.yml`.

## Core Invariants & Non-Obvious Gotchas
- **Strict recipe split:** Every recipe directory under `bloom/` must have both `pollen.sh` (online fetch/vendor; **no** `pkg_build()`/`pkg_install()`) and `flower.sh` (offline build; **no** `pkg_fetch()`/`uny_fetch_deps`). Legacy `buds/` and `docs/tree*` are forbidden.
- **ELF isolation (`DT_RPATH` + `PT_INTERP`):** Build outputs must use `$ORIGIN`-relative `DT_RPATH` (`--disable-new-dtags` in gcc specs) and a `/uny` `PT_INTERP`. Never leak `/uny/pkg/`, `/uny/build/`, or `/uny/sources/` into RPATH/RUNPATH. Enforced by `uny_verify_rpath` and `uny_verify_interp` in `tend/pollinate.sh`.
- **`unyc` `/uny/pkg -> /pkg` symlink:** Always pass a trailing slash on `find /uny/pkg/` and normalize paths with `readlink -f` so `find` descends into `/uny/pkg`.
- **Never glob `/uny/pkg/<pkg>/*` unsorted:** Use `uny_latest_pkg_dir <pkg>` instead of unsorted globs or legacy `LD_LIBRARY_PATH` / `get_pkgconfig_paths` helpers.
- **Centralized `.la` cleanup:** Never delete `.la` files globally inside recipes. `uny_finalize_pkg` removes `.la` files (pruning `dep/` and `meta/`), and `uny_stage_build_deps` drops staged `.la` symlinks.
- **Hardlink preservation:** `uny_atomic_strip` strips to a temp file and atomically renames (re-linking hardlink siblings when `nlink > 1`) so `binutils` `strip` never SIGBUSes on self-mapped libraries like `libsframe.so.3`; `uny_strip_pkg` / `uny_finalize_pkg` deduplicate by `stat -c '%d:%i'` (`dev:inode`); `uny_pack_split_fruits` preserves hardlinks with `cp -al` (fallback `cp -a`). In recipes like `bloom/g/git/flower.sh`, use `INSTALL_SYMLINKS=1` where applicable.
- **Pin checked-out harvest index:** `tend/grow-fruit.sh` seeds `/uny/cache/fresh-fruits.idx` from the checked-out `harvest/` dir and sets `_UNY_INDEX_REFRESHED=1` so `unyp` does not overwrite it with a stale CDN copy.
- **`pollen.idx` canonical upstream:** `U:` must always be the canonical upstream URL, never `github.com/unysrc/` (use optional `M:` for mirrors).
- **Live branch checkouts in CI:** `grow-fruit.yml` checks out `${{ github.ref_type == 'branch' && github.ref_name || github.sha }}` rather than hardcoding `main`.
- **Serialized harvest ownership:** `grow-fruit.yml` **never** pushes directly to `main`; it uploads a `fruit-stanza-*` artifact (`stanza.idx` + `meta.json`, 7-day retention) when `dry_run` is false. Only the concurrency-1 `.github/workflows/gardener.yml` job merges stanzas into `harvest/fresh-fruits.idx` / `harvest/stored-fruits.idx` in one atomic commit.
- **`gardener` is the sole automated scheduler:** `watch-upstream.yml` dispatches `pack-pollen.yml` (whose `UNY_AUTO_PAT` push to `harvest/pollen.idx` triggers `gardener.yml`). `grow-tree.yml` is manual-only (`workflow_dispatch`) fallback.
- **One-way `tree` → `root` trunk refresh:** After `tend/gardener.sh` pushes a harvest commit, it dispatches `3-grow-trunk.yaml` in `unypkg/root` (via `UNY_AUTO_PAT`) **only** when a newly harvested package is in `assortments/trunk.fruits`. `unypkg/root` never dispatches `unypkg/tree`.
- **`UNY_AUTO_PAT` vs `GITHUB_TOKEN` in `gardener.yml`:** Use `UNY_AUTO_PAT` for `gh workflow run grow-fruit.yml` (so completed builds trigger `workflow_run` back to `gardener.yml`), and `GITHUB_TOKEN` for `git push` (with `harvest/fresh-fruits.idx` / `stored-fruits.idx` excluded from `push.paths`) to avoid push loops.
- **Static DAG dashboard (`web/` + `status.json`):** `web/` is zero-build HTML/CSS/vanilla JS (no npm/bundlers); `tend/gardener.sh --status-json _site/status.json` emits the snapshot on both live and `dry_run` passes. Keep job-level concurrency split in `gardener.yml` (`gardener`: `cancel-in-progress: false`; `deploy-pages`: `cancel-in-progress: true`) so Pages deploys never block scheduling/harvesting.
- **Full-tree rebuild watermark (`harvest/rebuild-after`):** 1-line ISO-8601 UTC timestamp. Any fruit in `harvest/fresh-fruits.idx` whose `t:` build epoch is older than the watermark is scheduled for rebuild (auto-incrementing `UNY_PKG_REV` in `grow-fruit.sh`, preserving `pollen.idx` cache hits).
- **Relocatable shebangs & pollen symlinks:** `uny_sanitize_shebang` in `tend/pollinate.sh` rewrites cross-package interpreter shebangs (`#!/uny/pkg/<dep>/<ver>/bin/<interp>`) to `#!/uny/nux/bin/<interp>` inside `uny_finalize_pkg` (and repairs broken ones in bootstrapped trunks inside `tend/grow-fruit.sh`). `archiving_source` dereferences `/uny/pkg/*` symlinks before packing pollen, and `uny_prepare_build` repairs any dangling `/uny/pkg/` symlinks in extracted pollen trees.
- **Uploaded-asset release lookup:** `tend/grow-fruit.sh` resolves `unypkg/root` bootstrap tags via `gh api` requiring `.draft == false` and an uploaded `unypkg-*.tar.*` asset (`state == "uploaded"`) so parallel builds never race an in-flight trunk upload.

## Documentation & Context Maintenance
- Always read [docs/INDEX.md](docs/INDEX.md) first when touching a subsystem, then load only the specific `docs/*.md` file you need.
- Whenever architecture, harvest schemas, workflows, or invariants change, **propose updates to `AGENTS.md`, the relevant `docs/*.md`, and `docs/INDEX.md` in your final message** (do not auto-update them unless explicitly asked).
