#!/usr/bin/env python3
"""Check upstream git tags/commits for harvested buds against harvest/fresh-fruits.idx."""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import os
import re
import shlex
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from harvest import load_existing_idx, version_key  # noqa: E402


def discover_bud_files(buds_dir: str) -> list[tuple[str, str]]:
    """Return list of (pkg_name, bud_file_path) for all buds under buds/."""
    results: list[tuple[str, str]] = []
    if not os.path.isdir(buds_dir):
        return results

    for entry in sorted(os.listdir(buds_dir)):
        full = os.path.join(buds_dir, entry)
        if len(entry) == 1 and os.path.isdir(full):
            for sub in sorted(os.listdir(full)):
                sub_full = os.path.join(full, sub)
                if sub.endswith(".sh") and os.path.isfile(sub_full):
                    results.append((sub[:-3], sub_full))
                elif os.path.isdir(sub_full):
                    for fname in sorted(os.listdir(sub_full)):
                        if fname.endswith(".sh"):
                            results.append((sub, os.path.join(sub_full, fname)))
        elif entry.endswith(".sh") and os.path.isfile(full):
            results.append((entry[:-3], full))
        elif os.path.isdir(full):
            for fname in sorted(os.listdir(full)):
                if fname.endswith(".sh"):
                    results.append((entry, os.path.join(full, fname)))
    return results


def read_bud_git_spec(bud_path: str) -> tuple[str, str]:
    """Extract pkggit and tag_filter from a bud script without running pkg_build."""
    cmd = [
        "bash",
        "-c",
        'source "$1" >/dev/null 2>&1 || true; printf "%s\\n%s\\n" "${pkggit:-}" "${tag_filter:-}"',
        "_",
        bud_path,
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=10)
    lines = proc.stdout.splitlines()
    pkggit = lines[0].strip() if len(lines) > 0 else ""
    tag_filter = lines[1].strip() if len(lines) > 1 else ""
    return pkggit, tag_filter


def query_upstream(pkg: str, pkggit: str, tag_filter: str) -> tuple[str, str] | None:
    """Query git ls-remote and return (commit_hash, upstream_ver) or None."""
    parts = shlex.split(pkggit)
    if not parts:
        return None
    repo_url = parts[0]
    ref_patterns = parts[1:]

    is_heads = any("refs/heads/" in r for r in ref_patterns)
    cmd = ["git", "ls-remote", "--refs", "--sort=v:refname"]
    if not is_heads:
        cmd.append("--tags")
    cmd.append(repo_url)
    cmd.extend(ref_patterns)

    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
    except subprocess.TimeoutExpired:
        return None
    if proc.returncode != 0 or not proc.stdout.strip():
        return None

    regex_str = tag_filter or (".*" if is_heads else r"v[0-9.]+$")
    try:
        pat = re.compile(regex_str)
    except re.error:
        pat = re.compile(r"v[0-9.]+$")

    matched: list[tuple[str, str]] = []
    for line in proc.stdout.splitlines():
        cols = line.split("\t")
        if len(cols) != 2:
            continue
        commit, ref = cols[0].strip(), cols[1].strip()
        if pat.search(line):
            matched.append((commit, ref))

    if not matched:
        return None

    commit, ref = matched[-1]
    ver = ref.rsplit("/", 1)[-1]
    if ver.startswith("v"):
        ver = ver[1:]
    if ver.startswith(f"{pkg}-"):
        ver = ver[len(pkg) + 1 :]
    return commit, ver


def check_bud(
    pkg: str,
    bud_path: str,
    harvested_vers: dict[str, dict[str, str]],
) -> tuple[str, str] | None:
    """Return (pkg, reason) if upstream differs from harvested index, else None."""
    if not harvested_vers:
        return None
    pkggit, tag_filter = read_bud_git_spec(bud_path)
    if not pkggit:
        return None

    upstream = query_upstream(pkg, pkggit, tag_filter)
    if upstream is None:
        return None
    up_commit, up_ver = upstream

    # Match series if bud filename is <series>.sh (not bud.sh)
    bname = os.path.basename(bud_path)
    series = bname[:-3] if bname != "bud.sh" and bname != f"{pkg}.sh" else ""
    candidates = [
        (v, st)
        for v, st in harvested_vers.items()
        if not series or v == series or v.startswith(f"{series}.") or v.startswith(f"{series}-")
    ]
    if not candidates:
        return None

    best_ver, best_stanza = max(candidates, key=lambda item: version_key(item[0]))
    base_ver = best_ver.rsplit("-", 1)[0] if "-" in best_ver else best_ver
    old_commit = best_stanza.get("C", "")

    if up_ver and up_ver != base_ver and version_key(up_ver) > version_key(base_ver):
        return pkg, f"version {base_ver} -> {up_ver}"
    if old_commit and up_commit and up_commit != old_commit:
        return pkg, f"commit {old_commit[:10]} -> {up_commit[:10]} ({up_ver})"
    return None


def main() -> None:
    parser = argparse.ArgumentParser(description="Watch upstream git repos for changes vs fresh-fruits.idx.")
    parser.add_argument("--buds-dir", default="buds")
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
            pool.submit(check_bud, pkg, bpath, packages.get(pkg, {})): (pkg, bpath)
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
