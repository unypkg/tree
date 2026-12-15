#!/usr/bin/env python3
"""Plan batched topological DAG tiers for grow-tree.yml without hitting GitHub Actions limits."""

from __future__ import annotations

import argparse
import json
import os
import re
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from branches import build_graph, collect_cone, load_buds, load_idx_rdep_downstream, load_idx_versions, topo_tiers  # noqa: E402


def parse_pkg_list(raw: str) -> list[str]:
    """Split a comma/whitespace-separated list of package names."""
    return [tok for tok in re.split(r"[\s,]+", raw.strip()) if tok]


def filter_tiers(
    raw_tiers: list[list[str]],
    mode: str,
    idx_versions: dict[str, list[str]],
    exclude: set[str],
    target_nodes: set[str] | None = None,
) -> list[list[str]]:
    """Filter each tier's packages while preserving global tier indices."""
    filtered: list[list[str]] = []
    for tier in raw_tiers:
        items = [
            pkg
            for pkg in tier
            if pkg not in exclude
            and (target_nodes is None or pkg in target_nodes)
            and (mode != "missing" or pkg not in idx_versions)
        ]
        filtered.append(items)
    return filtered


def find_next_nonempty(
    tiers: list[list[str]],
    start_tier: int,
    start_batch: int,
    batch_size: int,
) -> tuple[int, int, list[str]]:
    """Return (effective_tier, effective_batch, batch_buds) or (-1, 0, []) if none left."""
    t = max(0, start_tier)
    b = max(0, start_batch)
    while t < len(tiers):
        items = tiers[t]
        start = b * batch_size
        if start < len(items):
            return t, b, items[start : start + batch_size]
        t += 1
        b = 0
    return -1, 0, []


def main() -> int:
    parser = argparse.ArgumentParser(description="Plan batched DAG tiers for grow-tree.yml.")
    parser.add_argument("--buds-dir", default="bloom", help="Path to bloom directory (default: bloom)")
    parser.add_argument("--idx", default="harvest/fresh-fruits.idx", help="Path to fresh-fruits.idx")
    parser.add_argument(
        "--mode",
        choices=["missing", "full", "downstream"],
        default="missing",
        help="Build mode: missing (unharvested), full (all buds), or downstream (pkgs + dependents)",
    )
    parser.add_argument("--pkgs", default="", help="Comma/space-separated seed packages for downstream mode")
    parser.add_argument("--exclude", default="", help="Comma/space-separated packages to skip")
    parser.add_argument("--tier", type=int, default=0, help="Starting tier index")
    parser.add_argument("--batch", type=int, default=0, help="Starting batch index within tier")
    parser.add_argument("--batch-size", type=int, default=100, help="Max buds per workflow run (1..200)")
    parser.add_argument(
        "--cone-by",
        choices=["rdep", "bdep"],
        default="rdep",
        help="Dependency edges for downstream mode: rdep (runtime/linked D:, default) or bdep (all build deps)",
    )
    parser.add_argument("--github-output", default="", help="Path to GITHUB_OUTPUT file")
    args = parser.parse_args()

    batch_size = max(1, min(args.batch_size, 200))
    exclude = set(parse_pkg_list(args.exclude))

    buds = load_buds(args.buds_dir)
    idx_versions = load_idx_versions(args.idx)
    nodes, upstream, downstream = build_graph(buds, include_external=True)

    target_nodes: set[str] | None = None
    seed_overrides: dict[str, list[str]] = {}
    if args.mode == "downstream":
        seeds = parse_pkg_list(args.pkgs)
        if not seeds:
            print("ERROR: --mode downstream requires non-empty --pkgs.", file=sys.stderr)
            return 2
        target_nodes = set()
        for raw_seed in seeds:
            seed_pkg = raw_seed.split("/", 1)[0]
            if seed_pkg not in nodes:
                print(f"ERROR: Unknown package in --pkgs: {raw_seed}", file=sys.stderr)
                return 2
            if "/" in raw_seed:
                seed_overrides.setdefault(seed_pkg, []).append(raw_seed)
            cone_edges = load_idx_rdep_downstream(args.idx) if args.cone_by == "rdep" else downstream
            sub_nodes, _ = collect_cone(seed_pkg, upstream, cone_edges, "downstream")
            target_nodes.update(p for p in sub_nodes if p in buds)

    raw_tiers = topo_tiers(nodes, upstream, buds_only=set(buds.keys()))
    tiers = filter_tiers(raw_tiers, args.mode, idx_versions, exclude, target_nodes)
    if seed_overrides:
        expanded_tiers: list[list[str]] = []
        for tier in tiers:
            new_tier: list[str] = []
            for p in tier:
                if p in seed_overrides:
                    new_tier.extend(seed_overrides[p])
                else:
                    new_tier.append(p)
            expanded_tiers.append(new_tier)
        tiers = expanded_tiers
    eff_tier, eff_batch, batch_buds = find_next_nonempty(tiers, args.tier, args.batch, batch_size)

    if eff_tier == -1:
        next_tier, next_batch, has_next = 0, 0, False
        tier_total = 0
    else:
        tier_total = len(tiers[eff_tier])
        nxt_t, nxt_b, nxt_buds = find_next_nonempty(tiers, eff_tier, eff_batch + 1, batch_size)
        if nxt_t == -1:
            next_tier, next_batch, has_next = 0, 0, False
        else:
            next_tier, next_batch, has_next = nxt_t, nxt_b, True

    total_remaining = sum(len(t) for t in tiers[eff_tier:]) - (eff_batch * batch_size if eff_tier >= 0 else 0)
    summary = (
        f"mode={args.mode} tier={eff_tier}/{max(0, len(tiers) - 1)} "
        f"batch={eff_batch} count={len(batch_buds)}/{tier_total} "
        f"remaining_after_start={max(0, total_remaining)} has_next={has_next}"
    )

    payload = {
        "buds": batch_buds,
        "effective_tier": eff_tier,
        "effective_batch": eff_batch,
        "tier_total": tier_total,
        "total_tiers": len(tiers),
        "has_next": has_next,
        "next_tier": next_tier,
        "next_batch": next_batch,
        "summary": summary,
    }

    if args.github_output:
        with open(args.github_output, "a", encoding="utf-8") as fh:
            fh.write(f"buds={json.dumps(batch_buds)}\n")
            fh.write(f"effective_tier={eff_tier}\n")
            fh.write(f"effective_batch={eff_batch}\n")
            fh.write(f"tier_total={tier_total}\n")
            fh.write(f"total_tiers={len(tiers)}\n")
            fh.write(f"has_next={'true' if has_next else 'false'}\n")
            fh.write(f"next_tier={next_tier}\n")
            fh.write(f"next_batch={next_batch}\n")
            fh.write(f"summary={summary}\n")

    print(json.dumps(payload, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
