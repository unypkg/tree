# Architecture — unypkg/tree

## End-to-End Lifecycle

```text
pollen.sh (online)
  └─ tend/pack-pollen.sh ──▶ unypkg/pollen (<pkg>-<ver>-pollen.tar.zst)
                         └──▶ harvest/pollen.idx (+ .minisig)

flower.sh (offline)
  └─ tend/fetch-pollen.sh (verify against harvest/pollen.idx)
  └─ tend/grow-fruit.sh
       ├─ bootstrap /uny from unypkg/root (trunk-* or sapling-*)
       ├─ seed /uny/cache from checked-out harvest/ (_UNY_INDEX_REFRESHED=1)
       ├─ install build deps from uny_bdeps (plus dev/lib splits)
       ├─ unyc chroot build via tend/pollinate.sh
       │    ├─ uny_stage_build_deps (links bdeps into $build_deps, drops .la symlinks)
       │    ├─ pkg_build()
       │    ├─ uny_finalize_pkg (centralized .la cleanup, ELF strip/dedup)
       │    ├─ uny_sanitize_rpath / uny_verify_rpath ($ORIGIN-only DT_RPATH)
       │    ├─ uny_sanitize_interp / uny_verify_interp (/uny PT_INTERP)
       │    └─ uny_pack_split_fruits (cp -al hardlink-preserving split .tar.zst)
       └─ publish release + .sha256 to unypkg/fruits
  └─ tend/gardener.sh --harvest (concurrency-1 in gardener.yml)
       └─ downloads fruit-stanza-* artifacts ──▶ tend/harvest.py --merge
       └─ harvest/fresh-fruits.idx + harvest/stored-fruits.idx (+ .minisig)
```

## Key Directories & Scripts

- `bloom/<char>/<pkg>/` — Split recipes (`pollen.sh` + `flower.sh`); slotted versions live under `<series>/`.
- `tend/pollinate.sh` — Core build/isolation/packing library sourced inside `grow-fruit.sh` and `unyc`.
- `tend/grow-fruit.sh` — Single-package build driver.
- `tend/gardener.sh` — Stateless Ready-Frontier scheduler & serialized harvest manager (see [gardener.md](gardener.md)).
- `tend/pack-pollen.sh` & `tend/fetch-pollen.sh` — Online vendoring and offline pollen verification.
- `tend/sync-unysrc.sh` — Selective mirroring of `uny_mirror_repo` upstreams to `unysrc`.
- `tend/branches.py` & `tend/plan-tree.py` — Topological DAG tiering helpers used by legacy manual `grow-tree.yml` (live DAG is served at [https://unypkg.github.io/tree/](https://unypkg.github.io/tree/)).
- `tend/harvest.py` & `tend/prune-fruits.py` — Index updates and superseded revision pruning.
- `tend/audit-rpath.sh`, `tend/audit-harvest.sh`, `tend/check-abi.py`, `tend/test-clean-root.sh` — Verification helpers.
- `assortments/` — Curated package lists (`trunk.fruits`, `lug.fruits`) parsed via `tend/lib-assortment.sh`.

## CI Workflows (`.github/workflows/`)

- `pack-pollen.yml` — Packs vendored source tarballs into `unypkg/pollen` and signs `harvest/pollen.idx.minisig`.
- `sync-unysrc.yml` — Daily mirror sync for `pollen.sh` entries declaring `uny_mirror_repo`.
- `grow-fruit.yml` — Pollen-first `fetch` → offline `grow` pipeline (uses live checkout ref, emits `fruit-stanza-*` artifact, zero direct pushes).
- `gardener.yml` — Concurrency-1 Ready-Frontier scheduler, serialized harvester, one-way `assortments/trunk.fruits` → `unypkg/root` trunk refresh trigger, and GitHub Pages deploy (`deploy-pages` job publishing `web/` + `status.json` to `https://unypkg.github.io/tree/`).
- `sort-trunk.yml`, `sort-lug.yml` — Maintains sorted `assortments/*.fruits`.
- `watch-upstream.yml` — Polls upstream versions/commits and dispatches `pack-pollen.yml` (whose `harvest/pollen.idx` push wakes `gardener.yml`).
- `grow-tree.yml` — Legacy manual-only (`workflow_dispatch`) tiered DAG builder fallback.
- `test-clean-root.yml` — Clean-root install check with `UNY_REQUIRE_SIG=1`.
- `validate.yml` — Shell/Python lint, strict `pollen.sh`/`flower.sh` split check, `harvest/pollen.idx` schema check, `assortments/*.fruits` validation, and DAG rendering.
