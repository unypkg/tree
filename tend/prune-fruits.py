#!/usr/bin/env python3
"""Prune superseded -1/-2 fruit releases while keeping fresh-fruits.idx and multi-series."""

from __future__ import annotations

import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from harvest import build_fresh_packages, get_bud_series, load_existing_idx, version_key, write_idx  # noqa: E402


def compute_prunable(
    stored: dict[str, dict[str, dict[str, str]]],
    fresh: dict[str, dict[str, dict[str, str]]],
    buds_dir: str,
    keep_per_series: int,
) -> tuple[dict[str, dict[str, dict[str, str]]], list[tuple[str, str]]]:
    """Return (retained_packages, [(pkg, ver), ...]) to prune."""
    retained: dict[str, dict[str, dict[str, str]]] = {}
    to_prune: list[tuple[str, str]] = []

    for pkg in sorted(stored):
        vers = stored[pkg]
        if not vers:
            continue

        keep_vers: set[str] = set(fresh.get(pkg, {}).keys())
        series = get_bud_series(buds_dir, pkg)

        if series:
            matched_any: set[str] = set()
            for s in series:
                matches = sorted(
                    (
                        v
                        for v in vers
                        if v == s or v.startswith(f"{s}.") or v.startswith(f"{s}-")
                    ),
                    key=version_key,
                )
                matched_any.update(matches)
                if keep_per_series > 0:
                    keep_vers.update(matches[-keep_per_series:])
            unmatched = sorted((v for v in vers if v not in matched_any), key=version_key)
            if keep_per_series > 0:
                keep_vers.update(unmatched[-keep_per_series:])
        else:
            all_sorted = sorted(vers.keys(), key=version_key)
            if keep_per_series > 0:
                keep_vers.update(all_sorted[-keep_per_series:])

        kept_map: dict[str, dict[str, str]] = {}
        for ver in sorted(vers, key=version_key):
            if ver in keep_vers:
                kept_map[ver] = vers[ver]
            else:
                to_prune.append((pkg, ver))
        if kept_map:
            retained[pkg] = kept_map

    return retained, to_prune


def main() -> None:
    parser = argparse.ArgumentParser(description="Prune superseded fruit releases and update stored-fruits.idx.")
    parser.add_argument("--stored", default="harvest/stored-fruits.idx")
    parser.add_argument("--fresh", default="harvest/fresh-fruits.idx")
    parser.add_argument("--legacy-out", default="harvest/fruits.idx")
    parser.add_argument("--buds-dir", default="bloom")
    parser.add_argument("--keep", type=int, default=2, help="Number of latest versions/revisions to keep per series")
    parser.add_argument("--fruits-repo", default=os.environ.get("UNY_FRUITS_REPO", "unypkg/fruits"))
    parser.add_argument("--delete-releases", action="store_true", help="Also delete pruned GitHub releases via gh")
    parser.add_argument("--apply", action="store_true", help="Actually write updated index files (and delete releases if requested)")
    args = parser.parse_args()

    stored_path = args.stored
    if not os.path.isfile(stored_path) and os.path.isfile(args.legacy_out):
        stored_path = args.legacy_out

    stored = load_existing_idx(stored_path)
    fresh = load_existing_idx(args.fresh) if os.path.isfile(args.fresh) else build_fresh_packages(stored, args.buds_dir)

    retained, to_prune = compute_prunable(stored, fresh, args.buds_dir, args.keep)

    if not to_prune:
        print("No superseded fruit versions to prune.")
        return

    for pkg, ver in to_prune:
        tag = f"{pkg}-{ver}"
        if args.apply and args.delete_releases:
            res = subprocess.run(
                ["gh", "-R", args.fruits_repo, "release", "delete", tag, "-y"],
                capture_output=True,
                text=True,
            )
            status = "deleted release" if res.returncode == 0 else f"release delete skipped ({res.stderr.strip()})"
            print(f"PRUNE {tag}: {status}")
        else:
            print(f"{'PRUNE' if args.apply else 'DRY-RUN prune'} {tag}")

    if args.apply:
        write_idx(args.stored, retained)
        if args.legacy_out and os.path.isfile(args.legacy_out):
            write_idx(args.legacy_out, retained)
        if args.fresh:
            write_idx(args.fresh, build_fresh_packages(retained, args.buds_dir))
        print(f"Pruned {len(to_prune)} superseded fruit version(s).")
    else:
        print(f"Dry run: {len(to_prune)} superseded fruit version(s) would be pruned (pass --apply to commit).")


if __name__ == "__main__":
    main()
