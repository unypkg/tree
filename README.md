# unypkg/tree

> *Branches, buds, and the harvest index.*

`unypkg/tree` holds the package recipes (**buds**), shared tending & DAG tooling (**tend**), and the **harvest** index for the `unypkg` ecosystem—growing on top of [`unypkg/root`](https://github.com/unypkg/root) and publishing compiled packages to [`unypkg/fruits`](https://github.com/unypkg/fruits).

## Structure

- **`buds/<pkg>/bud.sh`** — declarative package recipe (`pkggit`, `uny_bdeps`, `pkg_fetch`, `pkg_build`).
- **`buds/<pkg>/<series>.sh`** — parallel version series sourcing `bud.sh` (e.g. `buds/php/8.4.sh`, `buds/php/7.4.sh`).
- **`tend/pollinate.sh`** — shared build, source-fetch, transitive dependency-staging (`gcc -dumpspecs` + `$ORIGIN/../dep`), ELF finalization, and split-fruit packing library.
- **`tend/grow-fruit.sh`** — bootstraps `/uny` from `unypkg/root`, builds a bud inside `unyc`, auto-increments `UNY_PKG_REV` (`-1` → `-2`), verifies ELFs, splits `runtime` / `-dev` / `-doc` fruits, and publishes to `unypkg/fruits`.
- **`tend/harvest.py`** — generates and updates `harvest/fruits.idx` from `/uny/pkg/*/*/meta/{rdep,bdep,tchain}` and `.sha256` checksums.
- **`tend/branches.py`** — parses `buds/` and `harvest/fruits.idx` to compute topological build tiers (`--format tiers|tsort`), downstream rebuild cones (`--format downstream`), full-tree graphs (`--format dot|json`), and single-bud Mermaid diagrams (`--format mermaid --pkg <name>`).
- **`harvest/fruits.idx`** — `APKINDEX`-style `K:V` index read directly by `unyp` (POSIX `sh` + `awk`).
- **`.github/workflows/grow-fruit.yml`** — builds `bud` targets (`zstd`, `go`, `php/8.4`, or `php` for all series), publishes split `.tar.zst` releases to `unypkg/fruits`, and updates `harvest/fruits.idx`.
- **`.github/workflows/validate.yml`** — lints all `buds/**/*.sh`, `tend/*.sh`, and `tend/*.py` with `bash -n`, `shellcheck`, and `py_compile`.

## Ecosystem

- **[`unypkg/root`](https://github.com/unypkg/root)** — *the roots*: bootstrap toolchain and `/uny` base rootfs (`seedling`, `sapling`, `timber`).
- **[`unypkg/tree`](https://github.com/unypkg/tree)** — *the branches & buds*: package recipes (`buds/`), build helpers (`tend/`), and `harvest/fruits.idx`.
- **[`unypkg/fruits`](https://github.com/unypkg/fruits)** — *the harvest*: centralized split `.tar.zst` binary packages (`runtime`, `-dev`, `-doc`).
- **[`unypkg/unypkg`](https://github.com/unypkg/unypkg)** — *the gardener*: pure POSIX `sh` + `awk` package manager (`unyp`) and chroot runner (`unyc`).
