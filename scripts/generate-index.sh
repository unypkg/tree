#!/usr/bin/env bash
set -euo pipefail

# Generate index/packages.json from /uny/pkg/*/*/meta/{rdep,bdep,tchain}
PKG_ROOT="${1:-/uny/pkg}"
OUT_FILE="${2:-index/packages.json}"

mkdir -p "$(dirname "$OUT_FILE")"

python3 - "$PKG_ROOT" "$OUT_FILE" <<'PYEOF'
import json
import os
import sys

pkg_root, out_file = sys.argv[1], sys.argv[2]
packages = {}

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
            entry = {}
            for key in ("rdep", "bdep", "tchain"):
                meta_path = os.path.join(meta_dir, key)
                if os.path.isfile(meta_path):
                    with open(meta_path, encoding="utf-8") as fh:
                        entry[key] = [line.strip() for line in fh if line.strip()]
                else:
                    entry[key] = []
            packages.setdefault(pkg, {})[ver] = entry

with open(out_file, "w", encoding="utf-8") as fh:
    json.dump({"packages": packages}, fh, indent=2)
    fh.write("\n")

print(f"Wrote {len(packages)} packages to {out_file}")
PYEOF
