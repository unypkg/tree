#!/usr/bin/env bash
set -euo pipefail

# Generate or incrementally update harvest/fruits.json from /uny/pkg/*/*/meta/{rdep,bdep,tchain}
# and optional split fruit tarballs + .sha256 files in FRUITS_DIR.
PKG_ROOT="${1:-/uny/pkg}"
OUT_FILE="${2:-harvest/fruits.json}"
FRUITS_DIR="${3:-}"
FRUITS_REPO="${UNY_FRUITS_REPO:-unypkg/fruits}"

mkdir -p "$(dirname "$OUT_FILE")"

python3 - "$PKG_ROOT" "$OUT_FILE" "$FRUITS_DIR" "$FRUITS_REPO" <<'PYEOF'
import json
import os
import sys

pkg_root, out_file, fruits_dir, fruits_repo = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
packages = {}

if os.path.isfile(out_file):
    try:
        with open(out_file, encoding="utf-8") as fh:
            packages = json.load(fh).get("packages", {})
    except Exception:
        packages = {}

def parse_sha256(path):
    sums = {}
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as fh:
            for line in fh:
                parts = line.strip().split()
                if len(parts) == 2:
                    sums[parts[1]] = parts[0]
    return sums

if os.path.isdir(pkg_root):
    for pkg in sorted(os.listdir(pkg_root)):
        if pkg == "unypkg":
            continue
        pkg_dir = os.path.join(pkg_root, pkg)
        if not os.path.isdir(pkg_dir):
            continue
        for ver in sorted(os.listdir(pkg_dir)):
            ver_dir = os.path.join(pkg_dir, ver)
            meta_dir = os.path.join(ver_dir, "meta")
            if not os.path.isdir(meta_dir):
                continue
            entry = {
                "url_base": f"https://github.com/{fruits_repo}/releases/download/{pkg}-{ver}",
                "assets": {},
            }
            for key in ("rdep", "bdep", "tchain"):
                meta_path = os.path.join(meta_dir, key)
                if os.path.isfile(meta_path):
                    with open(meta_path, encoding="utf-8") as fh:
                        entry[key] = [line.strip() for line in fh if line.strip()]
                else:
                    entry[key] = []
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

with open(out_file, "w", encoding="utf-8") as fh:
    json.dump({"packages": packages}, fh, indent=2)
    fh.write("\n")

print(f"Wrote {len(packages)} packages to {out_file}")
PYEOF
