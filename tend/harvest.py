#!/usr/bin/env python3
"""Generate or incrementally update harvest/fruits.idx (K:V stanzas) from built package metadata."""

import argparse
import os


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


def collect_packages(
    pkg_root: str,
    existing: dict[str, dict[str, dict[str, str]]],
    fruits_dir: str,
    fruits_repo: str,
) -> dict[str, dict[str, dict[str, str]]]:
    """Merge metadata and optional split-fruit checksums from pkg_root into existing."""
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

            stanza: dict[str, str] = {
                "P": pkg,
                "V": ver,
                "U": f"https://github.com/{fruits_repo}/releases/download/{pkg}-{ver}",
                "D": " ".join(rdeps),
                "B": " ".join(bdeps),
                "T": " ".join(tchain),
            }

            if fruits_dir and os.path.isdir(fruits_dir):
                sums = parse_sha256(os.path.join(fruits_dir, f"{pkg}-{ver}.sha256"))
                kinds: list[str] = []
                hashes: list[str] = []
                for kind, fname in (
                    ("runtime", f"{pkg}-{ver}.tar.zst"),
                    ("dev", f"{pkg}-dev-{ver}.tar.zst"),
                    ("doc", f"{pkg}-doc-{ver}.tar.zst"),
                    ("src", f"{pkg}-src-{ver}.tar.zst"),
                ):
                    fpath = os.path.join(fruits_dir, fname)
                    if os.path.isfile(fpath):
                        kinds.append(kind)
                        if fname in sums:
                            hashes.append(f"{kind}={sums[fname]}")
                if not kinds:
                    continue
                stanza["A"] = " ".join(kinds)
                if hashes:
                    stanza["H"] = " ".join(hashes)

            packages.setdefault(pkg, {})[ver] = stanza

    return packages


def write_idx(path: str, packages: dict[str, dict[str, dict[str, str]]]) -> None:
    """Write packages in APKINDEX-style K:V stanzas sorted by pkg and ascending version."""
    field_order = ("P", "V", "U", "A", "D", "B", "T", "H")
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


def main() -> None:
    parser = argparse.ArgumentParser(description="Update harvest/fruits.idx from built packages.")
    parser.add_argument("pkg_root", nargs="?", default="/uny/pkg")
    parser.add_argument("out_file", nargs="?", default="harvest/fruits.idx")
    parser.add_argument("fruits_dir", nargs="?", default="")
    parser.add_argument("--fruits-repo", default=os.environ.get("UNY_FRUITS_REPO", "unypkg/fruits"))
    args = parser.parse_args()

    out_dir = os.path.dirname(args.out_file)
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)

    existing = load_existing_idx(args.out_file)
    packages = collect_packages(args.pkg_root, existing, args.fruits_dir, args.fruits_repo)
    write_idx(args.out_file, packages)

    print(f"Wrote {len(packages)} packages to {args.out_file}")


if __name__ == "__main__":
    main()
