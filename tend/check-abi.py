#!/usr/bin/env python3
"""Check shared-library ABI compatibility against the previous harvested fruit using abidiff."""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from harvest import load_existing_idx, version_key  # noqa: E402

SONAME_RE = re.compile(r"\(SONAME\)\s+Library soname:\s+\[([^\]]+)\]")
CORE_ABI_PKGS = frozenset({
    "glibc",
    "openssl",
    "zlib",
    "zstd",
    "pcre2",
    "libffi",
    "ncurses",
    "readline",
    "xz",
    "bzip2",
})


def load_assortment_pkgs(path: str) -> frozenset[str]:
    """Load base package names from an assortments/*.fruits file."""
    pkgs: set[str] = set()
    if not os.path.isfile(path):
        return frozenset()
    with open(path, encoding="utf-8") as fh:
        for raw in fh:
            line = raw.split("#", 1)[0].strip()
            if not line:
                continue
            base = re.split(r"[:/]", line, maxsplit=1)[0].strip()
            if base:
                pkgs.add(base)
    return frozenset(pkgs)


def is_shared_lib(path: str) -> bool:
    """Return True if path is a regular ELF shared object."""
    if os.path.islink(path) or not os.path.isfile(path):
        return False
    try:
        with open(path, "rb") as fh:
            hdr = fh.read(18)
        if len(hdr) < 18 or hdr[:4] != b"\x7fELF":
            return False
        # e_type == 3 (ET_DYN) in little-endian (offset 16..18)
        e_type = int.from_bytes(hdr[16:18], "little")
        return e_type == 3
    except OSError:
        return False


def get_soname(path: str) -> str:
    """Return ELF DT_SONAME or basename if none."""
    try:
        proc = subprocess.run(
            ["readelf", "-d", path],
            capture_output=True,
            text=True,
            timeout=10,
        )
        for line in proc.stdout.splitlines():
            m = SONAME_RE.search(line)
            if m:
                return m.group(1)
    except (OSError, subprocess.TimeoutExpired):
        pass
    return os.path.basename(path)


def collect_sonames(root_dir: str) -> dict[str, str]:
    """Map SONAME -> file path for shared objects under root_dir/lib."""
    lib_dir = os.path.join(root_dir, "lib")
    sonames: dict[str, str] = {}
    if not os.path.isdir(lib_dir):
        return sonames
    for dirpath, _, filenames in os.walk(lib_dir):
        for fname in sorted(filenames):
            if ".so" not in fname:
                continue
            fpath = os.path.join(dirpath, fname)
            if is_shared_lib(fpath):
                sname = get_soname(fpath)
                sonames.setdefault(sname, fpath)
    return sonames


def pick_previous_version(versions: dict[str, dict[str, str]], cur_ver: str) -> str | None:
    """Pick the best previous harvested version for ABI comparison."""
    candidates = [v for v in versions if v != cur_ver]
    if not candidates:
        return None
    cur_base = cur_ver.rsplit("-", 1)[0]
    cur_parts = cur_base.split(".")
    # Prefer same major.minor series when multiple series exist (e.g. php 8.4 vs 8.5)
    if len(cur_parts) >= 2:
        prefix = f"{cur_parts[0]}.{cur_parts[1]}"
        same_series = [v for v in candidates if v.startswith(f"{prefix}.") or v.startswith(f"{prefix}-")]
        if not same_series:
            return None
        candidates = same_series
    older = [v for v in candidates if version_key(v) <= version_key(cur_ver)]
    pool = older if older else candidates
    return max(pool, key=version_key)


def download_prev_fruit(pkg: str, ver: str, fruits_repo: str, dest_dir: str) -> str | None:
    """Download <pkg>-<ver>.tar.zst from fruits_repo into dest_dir."""
    archive = f"{pkg}-{ver}.tar.zst"
    tag = f"{pkg}-{ver}"
    if shutil.which("gh"):
        proc = subprocess.run(
            ["gh", "release", "download", tag, "-R", fruits_repo, "-p", archive, "-D", dest_dir],
            capture_output=True,
            text=True,
            timeout=120,
        )
        out_path = os.path.join(dest_dir, archive)
        if proc.returncode == 0 and os.path.isfile(out_path):
            return out_path
    return None


def main() -> int:
    parser = argparse.ArgumentParser(description="Check ABI compatibility of a built fruit using abidiff.")
    parser.add_argument("pkgname", help="Package name")
    parser.add_argument("pkg_dir", help="Path to built package directory (/uny/pkg/<pkg>/<ver>)")
    parser.add_argument("--idx", default="harvest/fresh-fruits.idx", help="Path to fresh-fruits.idx")
    parser.add_argument("--fruits-repo", default=os.environ.get("UNY_FRUITS_REPO", "unypkg/fruits"))
    parser.add_argument("--gate", default=os.environ.get("UNY_ABI_GATE", ""), choices=["", "off", "warn", "strict"])
    parser.add_argument(
        "--allow-bump",
        action="store_true",
        default=os.environ.get("UNY_ABI_ALLOW_BUMP", "no").lower() in ("1", "true", "yes"),
        help="Allow intentional SONAME/ABI break (for major version transitions)",
    )
    args = parser.parse_args()

    trunk_fruits_path = os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "assortments",
        "trunk.fruits",
    )
    strict_pkgs = CORE_ABI_PKGS | load_assortment_pkgs(trunk_fruits_path)
    gate = args.gate or ("strict" if args.pkgname in strict_pkgs else "warn")

    if gate == "off":
        return 0
    if not shutil.which("abidiff"):
        print("ABI check: abidiff not installed, skipping.")
        return 0

    new_sonames = collect_sonames(args.pkg_dir)
    if not new_sonames:
        print(f"ABI check: no shared libraries in {args.pkgname}, skipping.")
        return 0

    if not os.path.isfile(args.idx):
        print(f"ABI check: index {args.idx} not found, skipping.")
        return 0

    cur_ver = os.path.basename(os.path.abspath(args.pkg_dir))
    idx_data = load_existing_idx(args.idx)
    prev_ver = pick_previous_version(idx_data.get(args.pkgname, {}), cur_ver)
    if not prev_ver:
        print(f"ABI check: no previous harvested version for {args.pkgname}, skipping.")
        return 0

    with tempfile.TemporaryDirectory() as tmpd:
        archive = download_prev_fruit(args.pkgname, prev_ver, args.fruits_repo, tmpd)
        if not archive:
            print(f"ABI check: could not fetch {args.pkgname}-{prev_ver}.tar.zst, skipping.")
            return 0
        prev_dir = os.path.join(tmpd, "prev")
        os.makedirs(prev_dir, exist_ok=True)
        subprocess.run(["tar", "--zstd", "-xf", archive, "-C", prev_dir], check=True)
        old_sonames = collect_sonames(prev_dir)

        breaking: list[str] = []
        for sname, new_so in sorted(new_sonames.items()):
            old_so = old_sonames.get(sname)
            if not old_so:
                print(f"ABI check [{args.pkgname}]: new SONAME {sname}")
                continue
            proc = subprocess.run(
                ["abidiff", old_so, new_so],
                capture_output=True,
                text=True,
                timeout=60,
            )
            rc = proc.returncode
            if rc == 0:
                print(f"ABI check [{args.pkgname}]: {sname} unchanged vs {prev_ver}")
            elif rc & 8:
                print(f"ABI BREAK [{args.pkgname}]: {sname} incompatible vs {prev_ver} (rc={rc}):")
                if proc.stdout.strip():
                    print(proc.stdout.strip()[:2000])
                breaking.append(sname)
            elif rc & 4:
                print(f"ABI check [{args.pkgname}]: {sname} compatible additions vs {prev_ver}")
            else:
                print(f"ABI check [{args.pkgname}]: {sname} abidiff error (rc={rc}), ignoring.")

        removed = sorted(set(old_sonames) - set(new_sonames))
        for sname in removed:
            print(f"ABI BREAK [{args.pkgname}]: removed/bumped SONAME {sname} (was in {prev_ver})")
            breaking.append(f"removed:{sname}")

        if breaking and gate == "strict":
            if args.allow_bump:
                print(
                    f"WARNING: ABI gate override (allow_bump) active for {args.pkgname} ({', '.join(breaking)})",
                    file=sys.stderr,
                )
            else:
                print(f"ERROR: ABI gate failed for {args.pkgname} ({', '.join(breaking)})", file=sys.stderr)
                return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
