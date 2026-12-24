# Recipe Conventions — unypkg/tree

## Split Structure (`bloom/<char>/<pkg>/`)

Every package directory (and slotted series subdir like `bloom/p/php/8.4/`) must contain **both**:

- **`pollen.sh` (online):** Declares source URL/git repo, optional mirror config (`uny_mirror_repo`, `uny_mirror_upstream`, `pkg_mirror()`), and vendored dependencies (`uny_fetch_deps`). Must **not** define `pkg_build()` or `pkg_install()`.
- **`flower.sh` (offline):** Declares `pkgname`, `uny_bdeps=(...)`, optional `uny_rdeps=(...)`, optional `uny_lib_splits`, and `pkg_build()`. Must **not** define `pkg_fetch()` or `uny_fetch_deps`.

## Dependencies & Staging

- List build dependencies in `uny_bdeps=(...)`. `tend/grow-fruit.sh` installs them (and `glibc:lib`/`dev`, `gcc:lib-gomp`/`lib-atomic`/`dev`, or `<dep>:dev` as needed) before entering `unyc`.
- Inside `tend/pollinate.sh`, `uny_stage_build_deps` links declared build deps into `$build_deps` and drops staged `.la` symlinks (and legacy `.la` files in older build-root fruits) so libtool never chases stale absolute paths.
- Use `$build_deps` for staged include/lib/pkgconfig paths rather than hardcoding `/uny/pkg/<dep>/<ver>`.

## Lookup, Cleanup & Hardlink Rules

- **Never glob `/uny/pkg/<pkg>/*` unsorted:** Always resolve the newest installed prefix with `uny_latest_pkg_dir <pkg>`.
- **No legacy global helpers:** Do not use `LD_LIBRARY_PATH` globs or `get_pkgconfig_paths` (removed from `tend/` and `bloom/`).
- **Centralized `.la` cleanup:** Do not run global `find ... -name '*.la' -delete` inside `flower.sh`. `uny_finalize_pkg` handles `.la` removal centrally while pruning `dep/` and `meta/`.
- **Preserve hardlinks:** `uny_strip_pkg` strips in-place and deduplicates by `dev:inode`; `uny_pack_split_fruits` copies files with `cp -al` (fallback `cp -a`). Where upstream Makefiles support it (e.g., `bloom/g/git/flower.sh`), pass `INSTALL_SYMLINKS=1`.

## Split Packaging

- `uny_pack_split_fruits` automatically splits:
  - `dev`: `include/`, `lib/pkgconfig/`, `share/pkgconfig/`, `share/aclocal/`, `lib/cmake/`, `lib/*.a`, `lib/*.la`.
  - `doc`: `share/man/`, `share/doc/`, `share/info/`.
  - `src`: upstream source archive when packed.
  - Custom splits declared via `uny_lib_splits` (e.g., `lib`, `lib-gcc`, `lib-stdcxx`).
  - `run`: remaining runtime files (`bin/`, `lib/*.so*`, `dep/`, `meta/`, `etc/`, runtime `share/`).

## Lint Before Commit

```bash
bash -n bloom/<char>/<pkg>/*.sh
shellcheck -S warning bloom/<char>/<pkg>/*.sh
```
