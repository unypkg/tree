#!/usr/bin/env python3
"""Check upstream git tags/commits for harvested bloom packages using each pollen.sh."""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from harvest import get_bud_series, load_existing_idx, version_key  # noqa: E402


def discover_bud_files(buds_dir: str) -> list[tuple[str, str]]:
    """Return list of (pkg_name, pollen_file_path) for all packages and slots under bloom/."""
    results: list[tuple[str, str]] = []
    if not os.path.isdir(buds_dir):
        return results

    for entry in sorted(os.listdir(buds_dir)):
        full = os.path.join(buds_dir, entry)
        if len(entry) == 1 and os.path.isdir(full):
            for sub in sorted(os.listdir(full)):
                sub_full = os.path.join(full, sub)
                if os.path.isdir(sub_full):
                    pollen = os.path.join(sub_full, "pollen.sh")
                    if os.path.isfile(pollen):
                        results.append((sub, pollen))
                    for fname in sorted(os.listdir(sub_full)):
                        slot_pollen = os.path.join(sub_full, fname, "pollen.sh")
                        if os.path.isfile(slot_pollen):
                            results.append((sub, slot_pollen))
        elif os.path.isdir(full):
            pollen = os.path.join(full, "pollen.sh")
            if os.path.isfile(pollen):
                results.append((entry, pollen))
            for fname in sorted(os.listdir(full)):
                slot_pollen = os.path.join(full, fname, "pollen.sh")
                if os.path.isfile(slot_pollen):
                    results.append((entry, slot_pollen))
    return results


def probe_bud_upstream(bud_path: str) -> tuple[str, str] | None:
    """Run the bud's own pkg_fetch or uny_fetch_git with clone/download stubbed out."""
    bud_abs = os.path.abspath(bud_path)
    script = r"""
set +e
git_clone_source_repo() {
    pkg_git_repo="$(echo "${pkggit:-}" | cut -d' ' -f1)"
    pkg_git_repo_dir="$(basename "$pkg_git_repo" | cut -d. -f1)"
}
archiving_source() { :; }
version_details() { :; }
uny_git_commit_count() { echo "0"; }
check_for_repo_and_create() { :; }
pkg_prepare_source() { :; }
wget() { :; }
curl() { :; }
tar() { :; }
rm() { :; }
mv() { :; }
cd() { builtin cd "$@" 2>/dev/null || true; }
uny_fetch_git() {
    gitdepth="${gitdepth---depth=1}"
    tag_filter="${tag_filter:-v[0-9.]+$}"
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "$tag_filter" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | sed -e 's|.*/||' -e 's|^v||' -e "s|^${pkgname}-||")"
    latest_commit_id="$(echo "$latest_head" | cut -f1)"
}
source "$1" >/dev/null 2>&1
if declare -F pkg_fetch >/dev/null 2>&1; then
    pkg_fetch >/dev/null 2>&1
else
    uny_fetch_git >/dev/null 2>&1
fi
printf '__UNY_VER__=%s\n__UNY_COMMIT__=%s\n' "${latest_ver:-}" "${latest_commit_id:-}"
"""
    with tempfile.TemporaryDirectory() as tmpd:
        try:
            proc = subprocess.run(
                ["bash", "-c", script, "_", bud_abs],
                cwd=tmpd,
                capture_output=True,
                text=True,
                timeout=35,
            )
        except subprocess.TimeoutExpired:
            return None

    ver = ""
    commit = ""
    for line in proc.stdout.splitlines():
        if line.startswith("__UNY_VER__="):
            ver = line.split("=", 1)[1].strip()
        elif line.startswith("__UNY_COMMIT__="):
            commit = line.split("=", 1)[1].strip()
    if not ver and not commit:
        return None
    return commit, ver


def check_bud(
    pkg: str,
    bud_path: str,
    buds_dir: str,
    harvested_vers: dict[str, dict[str, str]],
) -> tuple[str, str] | None:
    """Return (pkg, reason) if upstream differs from harvested index, else None."""
    if not harvested_vers:
        return None

    upstream = probe_bud_upstream(bud_path)
    if upstream is None:
        return None
    up_commit, up_ver = upstream

    parent_dir = os.path.basename(os.path.dirname(bud_path))
    series_list = get_bud_series(buds_dir, pkg)
    if parent_dir != pkg and parent_dir in series_list:
        series = parent_dir
        candidates = [
            (v, st)
            for v, st in harvested_vers.items()
            if v == series or v.startswith(f"{series}.") or v.startswith(f"{series}-")
        ]
    elif series_list:
        # base pollen.sh alongside <series>/pollen.sh: only compare against versions not belonging to explicit series
        candidates = [
            (v, st)
            for v, st in harvested_vers.items()
            if not any(v == s or v.startswith(f"{s}.") or v.startswith(f"{s}-") for s in series_list)
        ]
    else:
        candidates = list(harvested_vers.items())

    if not candidates:
        return None

    best_ver, best_stanza = max(candidates, key=lambda item: version_key(item[0]))
    base_ver = best_ver.rsplit("-", 1)[0] if "-" in best_ver else best_ver
    old_commit = best_stanza.get("C", "")

    if old_commit and up_commit and up_commit != old_commit:
        target = f"{pkg}/{parent_dir}" if (parent_dir != pkg and parent_dir in series_list) else pkg
        return target, f"commit {old_commit[:10]} -> {up_commit[:10]} ({up_ver or base_ver})"
    if up_ver and up_ver != base_ver and version_key(up_ver) > version_key(base_ver):
        # Ignore rolling date-less hash versions when commit already matches or is unavailable
        if not (old_commit and up_commit and up_commit == old_commit):
            target = f"{pkg}/{parent_dir}" if (parent_dir != pkg and parent_dir in series_list) else pkg
            return target, f"version {base_ver} -> {up_ver}"
    return None


def main() -> None:
    parser = argparse.ArgumentParser(description="Watch upstream git repos for changes vs fresh-fruits.idx.")
    parser.add_argument("--buds-dir", default="bloom")
    parser.add_argument("--index", default="harvest/fresh-fruits.idx")
    parser.add_argument("--workers", type=int, default=16)
    parser.add_argument("--github-output", default="")
    args = parser.parse_args()

    idx_path = args.index
    if not os.path.isfile(idx_path) and os.path.isfile("harvest/fruits.idx"):
        idx_path = "harvest/fruits.idx"

    packages = load_existing_idx(idx_path)
    bud_files = discover_bud_files(args.buds_dir)

    changed: dict[str, str] = {}
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        futs = {
            pool.submit(check_bud, pkg, bpath, args.buds_dir, packages.get(pkg, {})): (pkg, bpath)
            for pkg, bpath in bud_files
        }
        for fut in as_completed(futs):
            res = fut.result()
            if res is not None:
                pkg, reason = res
                changed[pkg] = reason

    changed_list = sorted(changed)
    for pkg in changed_list:
        print(f"{pkg}: {changed[pkg]}")

    if args.github_output:
        with open(args.github_output, "a", encoding="utf-8") as fh:
            fh.write(f"has_changes={'true' if changed_list else 'false'}\n")
            fh.write(f"changed={','.join(changed_list)}\n")


if __name__ == "__main__":
    main()
