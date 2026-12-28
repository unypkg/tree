# Harvest Index Formats — unypkg/tree

All indices live under `harvest/` as blank-line-separated `K:V` stanzas, each accompanied by a `.minisig` signature verified by `unyp` / `tend/fetch-pollen.sh`.

## `harvest/pollen.idx`

Tracks deterministic, vendored source tarballs in `unypkg/pollen`.

| Key | Required | Description |
| :--- | :--- | :--- |
| `P` | Yes | Package name (e.g., `abseil-cpp`, `autoconf`). |
| `V` | Yes | Upstream version string (without `-<rev>`). |
| `F` | Yes | Archive filename (`<pkg>-<ver>-pollen.tar.zst`). |
| `H` | Yes | SHA-256 hex digest of the archive. |
| `Z` | Yes | Archive size in bytes. |
| `C` | Yes | Upstream git commit SHA. |
| `t` | Yes | Unix epoch timestamp when packed. |
| `U` | Yes | Canonical upstream URL (**never** `github.com/unysrc/`). |
| `M` | No | Mirror URL (e.g., `https://github.com/unysrc/<repo>.git`). |

Validated on every push/PR by `.github/workflows/validate.yml`.

## `harvest/fresh-fruits.idx` & `harvest/stored-fruits.idx`

- **`fresh-fruits.idx`**: Latest build per package/series (consumed by `unyp` by default).
- **`stored-fruits.idx`**: Historical archive of all published revisions (used by `unyp search -a` and pinned lookups).

| Key | Description |
| :--- | :--- |
| `P` | Package name. |
| `V` | Full version-revision (`<ver>-<rev>`). |
| `U` | Base GitHub Releases download URL in `unypkg/fruits`. |
| `A` | Space-separated list of available splits (e.g., `run lib dev doc`). Older historical entries in `stored-fruits.idx` may use `runtime`. |
| `D` | Space-separated runtime dependency packages (`<pkg>/<ver>-<rev>`), when present. |
| `R` | Per-split runtime dependency map (`<split>=<dep>/<ver>:<dep_split>,...` or `-` for none). |
| `B` | Space-separated build dependencies (`uny_bdeps`) recorded at build time. |
| `T` | Space-separated toolchain packages recorded at build time. |
| `C` | Upstream git commit SHA. |
| `t` | Unix epoch timestamp of harvest. |
| `Z` | Space-separated archive sizes (`<split>=<bytes>`). |
| `H` | Space-separated SHA-256 checksums (`<split>=<hex>`). |
| `provides` | Space-separated sorted unique `DT_SONAME` exports from ELF objects in the fruit (omitted if empty). |
| `needs` | Space-separated sorted unique external `DT_NEEDED` SONAMEs excluding own `provides` and core `glibc`/vDSO SONAMEs (omitted if empty). |

## Index Invariants

- Never commit manual edits to `harvest/*.idx` without re-signing the corresponding `.minisig`.
- In `tend/grow-fruit.sh`, copy the checked-out `harvest/fresh-fruits.idx` (and `.minisig` if present) into `/uny/cache/` and export `_UNY_INDEX_REFRESHED=1` so `unyp` never clobbers it with a stale CDN fetch.
