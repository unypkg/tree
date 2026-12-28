#!/usr/bin/env python3
"""Generate or incrementally update harvest/fruits.idx (K:V stanzas) from built package metadata."""

import argparse
import glob
import os
import shutil
import subprocess
import time


def version_key(ver: str) -> list[tuple[int, int | str]]:
    """Sort key splitting version tokens into numeric and lexical parts."""
    parts: list[tuple[int, int | str]] = []
    for tok in ver.replace("-", ".").split("."):
        parts.append((0, int(tok)) if tok.isdigit() else (1, tok))
    return parts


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


def load_existing_idx(path: str) -> dict[str, dict[str, dict[str, str]]]:
    """Parse existing harvest/fruits.idx K:V stanzas into {pkg: {ver: fields}}."""
    packages: dict[str, dict[str, dict[str, str]]] = {}
    if not os.path.isfile(path):
        return packages

    current: dict[str, str] = {}
    with open(path, encoding="utf-8") as fh:
        for raw in fh:
            line = raw.rstrip("\n")
            if not line:
                if "P" in current and "V" in current:
                    packages.setdefault(current["P"], {})[current["V"]] = current
                current = {}
                continue
            if ":" in line:
                k, v = line.split(":", 1)
                current[k] = v
    if "P" in current and "V" in current:
        packages.setdefault(current["P"], {})[current["V"]] = current
    return packages


def detect_split_archives(fruits_dir: str, pkg: str, ver: str) -> list[tuple[str, str]]:
    """Return ordered list of (split_name, filename) present in fruits_dir for pkg-ver."""
    if not fruits_dir or not os.path.isdir(fruits_dir):
        return []
    found: dict[str, str] = {}
    run_fname = f"{pkg}-{ver}.tar.zst"
    if os.path.isfile(os.path.join(fruits_dir, run_fname)):
        found["run"] = run_fname
    prefix = f"{pkg}-"
    suffix = f"-{ver}.tar.zst"
    for entry in sorted(os.listdir(fruits_dir)):
        if not (entry.startswith(prefix) and entry.endswith(suffix)):
            continue
        split_name = entry[len(prefix) : -len(suffix)]
        if split_name and split_name not in found:
            found[split_name] = entry
    ordered: list[tuple[str, str]] = []
    if "run" in found:
        ordered.append(("run", found.pop("run")))
    if "lib" in found:
        ordered.append(("lib", found.pop("lib")))
    for k in sorted(k for k in found if k.startswith("lib-")):
        ordered.append((k, found.pop(k)))
    for k in ("dev", "doc", "src"):
        if k in found:
            ordered.append((k, found.pop(k)))
    for k in sorted(found):
        ordered.append((k, found[k]))
    return ordered


def collect_packages(
    pkg_root: str,
    existing: dict[str, dict[str, dict[str, str]]],
    fruits_dir: str,
    fruits_repo: str,
) -> dict[str, dict[str, dict[str, str]]]:
    """Merge metadata and optional split-fruit checksums/sizes/per-split rdeps from pkg_root into existing."""
    packages = {p: dict(vers) for p, vers in existing.items()}
    if not os.path.isdir(pkg_root):
        return packages

    for pkg in sorted(os.listdir(pkg_root)):
        if pkg == "unypkg":
            continue
        pkg_dir = os.path.join(pkg_root, pkg)
        if not os.path.isdir(pkg_dir):
            continue
        for ver in sorted(os.listdir(pkg_dir), key=version_key):
            meta_dir = os.path.join(pkg_dir, ver, "meta")
            if not os.path.isdir(meta_dir):
                continue

            rdeps = [r.removeprefix("unypkg/") for r in read_meta_list(os.path.join(meta_dir, "rdep"))]
            bdeps = [b.removeprefix("unypkg/") for b in read_meta_list(os.path.join(meta_dir, "bdep"))]
            tchain = [t.removeprefix("unypkg/") for t in read_meta_list(os.path.join(meta_dir, "tchain"))]
            commits = read_meta_list(os.path.join(meta_dir, "commit"))

            stanza: dict[str, str] = {
                "P": pkg,
                "V": ver,
                "U": f"https://github.com/{fruits_repo}/releases/download/{pkg}-{ver}",
                "D": " ".join(rdeps),
                "B": " ".join(bdeps),
                "T": " ".join(tchain),
                "C": commits[0] if commits else "",
                "t": str(int(time.time())),
            }

            split_rdeps: list[str] = []
            for entry in sorted(os.listdir(meta_dir)):
                if not entry.startswith("rdep."):
                    continue
                sp = entry[5:]
                if not sp:
                    continue
                sp_list = [r.removeprefix("unypkg/") for r in read_meta_list(os.path.join(meta_dir, entry))]
                split_rdeps.append(f"{sp}={','.join(sp_list) if sp_list else '-'}")

            if fruits_dir and os.path.isdir(fruits_dir):
                sums = parse_sha256(os.path.join(fruits_dir, f"{pkg}-{ver}.sha256"))
                kinds: list[str] = []
                hashes: list[str] = []
                sizes: list[str] = []
                for kind, fname in detect_split_archives(fruits_dir, pkg, ver):
                    fpath = os.path.join(fruits_dir, fname)
                    kinds.append(kind)
                    if fname in sums:
                        hashes.append(f"{kind}={sums[fname]}")
                    sizes.append(f"{kind}={os.path.getsize(fpath)}")
                if not kinds:
                    continue
                stanza["A"] = " ".join(kinds)
                if hashes:
                    stanza["H"] = " ".join(hashes)
                if sizes:
                    stanza["Z"] = " ".join(sizes)
            if split_rdeps:
                stanza["R"] = " ".join(split_rdeps)
            elf_provides = read_meta_list(os.path.join(meta_dir, "elf_provides"))
            if elf_provides:
                stanza["provides"] = " ".join(sorted(set(elf_provides)))
            elf_needs = read_meta_list(os.path.join(meta_dir, "elf_needs"))
            if elf_needs:
                stanza["needs"] = " ".join(sorted(set(elf_needs)))

            packages.setdefault(pkg, {})[ver] = stanza

    return packages


def write_idx(path: str, packages: dict[str, dict[str, dict[str, str]]]) -> None:
    """Write packages in APKINDEX-style K:V stanzas sorted by pkg and ascending version."""
    field_order = ("P", "V", "U", "A", "D", "R", "B", "T", "C", "t", "Z", "H", "provides", "needs")
    with open(path, "w", encoding="utf-8") as fh:
        first = True
        for pkg in sorted(packages):
            for ver in sorted(packages[pkg], key=version_key):
                if not first:
                    fh.write("\n")
                first = False
                stanza = packages[pkg][ver]
                for key in field_order:
                    val = stanza.get(key, "")
                    if val:
                        fh.write(f"{key}:{val}\n")


def merge_idx_files(
    existing: dict[str, dict[str, dict[str, str]]],
    idx_paths: list[str],
) -> dict[str, dict[str, dict[str, str]]]:
    """Merge stanzas from one or more .idx files into existing."""
    packages = {p: dict(vers) for p, vers in existing.items()}
    for path in idx_paths:
        if not os.path.isfile(path):
            continue
        incoming = load_existing_idx(path)
        for pkg, vers in incoming.items():
            packages.setdefault(pkg, {}).update(vers)
    return packages


def get_bud_series(buds_dir: str, pkg: str) -> list[str]:
    """Return explicit active series prefixes (e.g. ['7.4', '8.4']) from bloom/<bucket>/<pkg>/<series>/flower.sh."""
    pkg_dir = os.path.join(buds_dir, pkg[0].lower(), pkg) if pkg else ""
    if not pkg_dir or not os.path.isdir(pkg_dir):
        pkg_dir = os.path.join(buds_dir, pkg)
    if not os.path.isdir(pkg_dir):
        return []
    series: list[str] = []
    for fname in sorted(os.listdir(pkg_dir)):
        sub_dir = os.path.join(pkg_dir, fname)
        if os.path.isdir(sub_dir) and os.path.isfile(os.path.join(sub_dir, "flower.sh")):
            series.append(fname)
    return series


def build_fresh_packages(
    packages: dict[str, dict[str, dict[str, str]]],
    buds_dir: str = "bloom",
) -> dict[str, dict[str, dict[str, str]]]:
    """Keep only the latest version/revision per package (or per active bud series)."""
    fresh: dict[str, dict[str, dict[str, str]]] = {}
    for pkg, vers in packages.items():
        if not vers:
            continue
        series = get_bud_series(buds_dir, pkg)
        selected: dict[str, dict[str, str]] = {}
        if series:
            for s in series:
                matches = [
                    v for v in vers
                    if v == s or v.startswith(f"{s}.") or v.startswith(f"{s}-")
                ]
                if matches:
                    best = max(matches, key=lambda v: (1 if vers[v].get("t", "").isdigit() else 0, version_key(v)))
                    selected[best] = vers[best]
            if os.path.isfile(os.path.join(buds_dir, pkg[0].lower(), pkg, "flower.sh")) or os.path.isfile(os.path.join(buds_dir, pkg, "flower.sh")):
                best = max(vers.keys(), key=lambda v: (1 if vers[v].get("t", "").isdigit() else 0, version_key(v)))
                selected[best] = vers[best]
        if not selected:
            best = max(vers.keys(), key=lambda v: (1 if vers[v].get("t", "").isdigit() else 0, version_key(v)))
            selected[best] = vers[best]
        fresh[pkg] = selected
    return fresh


def find_rsign_bin() -> str | None:
    """Locate the rsign binary in PATH or /uny/pkg/rsign2."""
    rsign_bin = shutil.which("rsign")
    if rsign_bin:
        return rsign_bin
    for cand in sorted(glob.glob("/uny/pkg/rsign2/*/bin/rsign"), reverse=True):
        if os.path.isfile(cand) and os.access(cand, os.X_OK):
            return cand
    return None


def sign_index(idx_path: str, key_file: str, channel: str) -> None:
    """Sign idx_path with rsign2 producing <idx_path>.minisig if key_file is provided."""
    if not key_file:
        return
    if not os.path.isfile(key_file):
        raise FileNotFoundError(f"Signing key file not found: {key_file}")
    rsign_bin = find_rsign_bin()
    if not rsign_bin:
        raise RuntimeError("rsign binary not found in PATH or /uny/pkg/rsign2/*/bin/rsign")
    ts = int(time.time())
    sig_path = f"{idx_path}.minisig"
    trusted_comment = f"channel={channel} ts={ts}"
    subprocess.run(
        [rsign_bin, "sign", idx_path, "-s", key_file, "-x", sig_path, "-t", trusted_comment],
        check=True,
    )
    print(f"Signed {idx_path} -> {sig_path} ({trusted_comment})")


def main() -> None:
    parser = argparse.ArgumentParser(description="Update harvest/fruits.idx from built packages.")
    parser.add_argument("pkg_root", nargs="?", default="/uny/pkg")
    parser.add_argument("out_file", nargs="?", default="harvest/fruits.idx")
    parser.add_argument("fruits_dir", nargs="?", default="")
    parser.add_argument("--fruits-repo", default=os.environ.get("UNY_FRUITS_REPO", "unypkg/fruits"))
    parser.add_argument("--buds-dir", default="bloom", help="Path to bloom directory for active series detection")
    parser.add_argument(
        "--merge",
        nargs="+",
        default=[],
        help="Merge one or more .idx fragment files into out_file instead of scanning pkg_root",
    )
    parser.add_argument("--out", default="", help="Override output .idx file path")
    parser.add_argument("--fresh-out", default="", help="Optional path to write fresh-fruits.idx (latest per package/series)")
    parser.add_argument("--stored-out", default="", help="Optional path to write stored-fruits.idx (complete archive)")
    parser.add_argument(
        "--sign-key",
        default=os.environ.get("UNY_SIGN_KEY_FILE", ""),
        help="Path to rsign2 secret key file for signing .idx outputs",
    )
    parser.add_argument(
        "--channel",
        default=os.environ.get("UNY_CHANNEL", "rolling"),
        help="Release channel name embedded in trusted comment (default: rolling)",
    )
    args = parser.parse_args()

    out_file = args.out or args.out_file
    out_dir = os.path.dirname(out_file)
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)

    existing = load_existing_idx(out_file)
    if args.merge:
        packages = merge_idx_files(existing, args.merge)
    else:
        packages = collect_packages(args.pkg_root, existing, args.fruits_dir, args.fruits_repo)
    write_idx(out_file, packages)

    if args.stored_out:
        stored_dir = os.path.dirname(args.stored_out)
        if stored_dir:
            os.makedirs(stored_dir, exist_ok=True)
        write_idx(args.stored_out, packages)
        sign_index(args.stored_out, args.sign_key, args.channel)
    elif os.path.basename(out_file) == "stored-fruits.idx":
        sign_index(out_file, args.sign_key, args.channel)

    if args.fresh_out:
        fresh_dir = os.path.dirname(args.fresh_out)
        if fresh_dir:
            os.makedirs(fresh_dir, exist_ok=True)
        fresh = build_fresh_packages(packages, args.buds_dir)
        write_idx(args.fresh_out, fresh)
        sign_index(args.fresh_out, args.sign_key, args.channel)
    elif os.path.basename(out_file) == "fresh-fruits.idx":
        sign_index(out_file, args.sign_key, args.channel)

    print(f"Wrote {len(packages)} packages to {out_file}")


if __name__ == "__main__":
    main()
