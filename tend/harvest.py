#!/usr/bin/env python3
"""Generate or incrementally update harvest/fruits.json from built package metadata."""

import argparse
import json
import os


def parse_sha256(path: str) -> dict[str, str]:
    """Read a sha256sum file into a {filename: digest} mapping."""
    sums: dict[str, str] = {}
    if not os.path.isfile(path):
        return sums
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            parts = line.strip().split()
            if len(parts) == 2:
                sums[parts[1]] = parts[0]
    return sums


def read_meta_list(path: str) -> list[str]:
    """Read non-empty lines from a meta/{rdep,bdep,tchain} file."""
    if not os.path.isfile(path):
        return []
    with open(path, encoding="utf-8") as fh:
        return [line.strip() for line in fh if line.strip()]


def collect_packages(
    pkg_root: str,
    existing: dict,
    fruits_dir: str,
    fruits_repo: str,
) -> dict:
    """Merge metadata and optional split-fruit checksums from pkg_root into existing."""
    packages = dict(existing)
    if not os.path.isdir(pkg_root):
        return packages

    for pkg in sorted(os.listdir(pkg_root)):
        if pkg == "unypkg":
            continue
        pkg_dir = os.path.join(pkg_root, pkg)
        if not os.path.isdir(pkg_dir):
            continue
        for ver in sorted(os.listdir(pkg_dir)):
            meta_dir = os.path.join(pkg_dir, ver, "meta")
            if not os.path.isdir(meta_dir):
                continue

            entry: dict = {
                "url_base": f"https://github.com/{fruits_repo}/releases/download/{pkg}-{ver}",
                "assets": {},
                "rdep": read_meta_list(os.path.join(meta_dir, "rdep")),
                "bdep": read_meta_list(os.path.join(meta_dir, "bdep")),
                "tchain": read_meta_list(os.path.join(meta_dir, "tchain")),
            }

            if fruits_dir and os.path.isdir(fruits_dir):
                sums = parse_sha256(os.path.join(fruits_dir, f"{pkg}-{ver}.sha256"))
                for kind, fname in (
                    ("runtime", f"{pkg}-{ver}.tar.zst"),
                    ("dev", f"{pkg}-dev-{ver}.tar.zst"),
                    ("doc", f"{pkg}-doc-{ver}.tar.zst"),
                ):
                    fpath = os.path.join(fruits_dir, fname)
                    if os.path.isfile(fpath):
                        entry["assets"][kind] = {
                            "file": fname,
                            "size": os.path.getsize(fpath),
                            "sha256": sums.get(fname, ""),
                        }

            packages.setdefault(pkg, {})[ver] = entry

    return packages


def main() -> None:
    parser = argparse.ArgumentParser(description="Update harvest/fruits.json from built packages.")
    parser.add_argument("pkg_root", nargs="?", default="/uny/pkg")
    parser.add_argument("out_file", nargs="?", default="harvest/fruits.json")
    parser.add_argument("fruits_dir", nargs="?", default="")
    parser.add_argument("--fruits-repo", default=os.environ.get("UNY_FRUITS_REPO", "unypkg/fruits"))
    args = parser.parse_args()

    out_dir = os.path.dirname(args.out_file)
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)

    existing: dict = {}
    if os.path.isfile(args.out_file):
        try:
            with open(args.out_file, encoding="utf-8") as fh:
                existing = json.load(fh).get("packages", {})
        except Exception:
            existing = {}

    packages = collect_packages(args.pkg_root, existing, args.fruits_dir, args.fruits_repo)
    with open(args.out_file, "w", encoding="utf-8") as fh:
        json.dump({"packages": packages}, fh, indent=2)
        fh.write("\n")

    print(f"Wrote {len(packages)} packages to {args.out_file}")


if __name__ == "__main__":
    main()
