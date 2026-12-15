#!/usr/bin/env python3
"""Build and visualize the unypkg dependency DAG from bloom/ and harvest/fruits.idx."""

from __future__ import annotations

import argparse
from collections import defaultdict, deque
import json
import os
import re
import sys

_BDEPS_RE = re.compile(r"(?:uny_bdeps|UNY_BDEPS)\s*=\s*\((.*?)\)", re.DOTALL)
_TOKEN_RE = re.compile(r'"([^"]+)"|\'([^\']+)\'|([^\s#]+)')


def parse_bud_bdeps(path: str) -> list[str]:
    """Extract uny_bdeps / UNY_BDEPS package names from a bud shell script."""
    with open(path, encoding="utf-8") as fh:
        raw = fh.read()

    # Strip full-line and inline comments before matching array contents.
    lines = []
    for line in raw.splitlines():
        stripped = line.lstrip()
        if stripped.startswith("#"):
            continue
        lines.append(line)
    cleaned = "\n".join(lines)

    deps: list[str] = []
    seen: set[str] = set()
    for match in _BDEPS_RE.finditer(cleaned):
        body = match.group(1)
        for tok_match in _TOKEN_RE.finditer(body):
            tok = tok_match.group(1) or tok_match.group(2) or tok_match.group(3)
            if not tok or tok.startswith("$") or tok.startswith("@"):
                continue
            pkg = tok.removeprefix("unypkg/").split("/", 1)[0]
            if pkg and pkg not in seen:
                seen.add(pkg)
                deps.append(pkg)
    return deps


def _load_bud_entry(buds: dict[str, list[str]], entry: str, full: str) -> None:
    """Load a single bloom directory or .sh file into buds."""
    if os.path.isdir(full):
        flower_sh = os.path.join(full, "flower.sh")
        if os.path.isfile(flower_sh):
            buds[entry] = parse_bud_bdeps(flower_sh)
            return
        # Series-only directory without flower.sh: union bdeps across */flower.sh
        merged: list[str] = []
        seen: set[str] = set()
        for fname in sorted(os.listdir(full)):
            sub_flower = os.path.join(full, fname, "flower.sh")
            if os.path.isfile(sub_flower):
                for dep in parse_bud_bdeps(sub_flower):
                    if dep not in seen:
                        seen.add(dep)
                        merged.append(dep)
        if merged:
            buds[entry] = merged
    elif entry.endswith(".sh"):
        buds[entry.removesuffix(".sh")] = parse_bud_bdeps(full)


def load_buds(buds_dir: str) -> dict[str, list[str]]:
    """Load {pkg: [bdep, ...]} for all flowers under bloom/ (supports 1-char buckets)."""
    buds: dict[str, list[str]] = {}
    if not os.path.isdir(buds_dir):
        return buds

    for entry in sorted(os.listdir(buds_dir)):
        full = os.path.join(buds_dir, entry)
        if len(entry) == 1 and os.path.isdir(full):
            for sub in sorted(os.listdir(full)):
                _load_bud_entry(buds, sub, os.path.join(full, sub))
        else:
            _load_bud_entry(buds, entry, full)
    return buds


def load_idx_versions(idx_path: str) -> dict[str, list[str]]:
    """Read harvested versions per package from harvest/fruits.idx."""
    versions: dict[str, list[str]] = defaultdict(list)
    if not idx_path or not os.path.isfile(idx_path):
        return versions
    cur_p = ""
    cur_v = ""
    with open(idx_path, encoding="utf-8") as fh:
        for raw in fh:
            line = raw.rstrip("\n")
            if not line:
                if cur_p and cur_v:
                    versions[cur_p].append(cur_v)
                cur_p = ""
                cur_v = ""
                continue
            if line.startswith("P:"):
                cur_p = line[2:]
            elif line.startswith("V:"):
                cur_v = line[2:]
    if cur_p and cur_v:
        versions[cur_p].append(cur_v)
    return versions


def load_idx_rdep_downstream(idx_path: str) -> dict[str, list[str]]:
    """Return {dep_pkg: [dependent_pkg, ...]} from D: (meta/rdep) fields in fresh-fruits.idx."""
    rdep_down: dict[str, set[str]] = defaultdict(set)
    if not idx_path or not os.path.isfile(idx_path):
        return {}
    cur_p = ""
    with open(idx_path, encoding="utf-8") as fh:
        for raw in fh:
            line = raw.rstrip("\n")
            if not line:
                cur_p = ""
            elif line.startswith("P:"):
                cur_p = line[2:].strip()
            elif line.startswith("D:") and cur_p:
                for tok in line[2:].split():
                    dep = tok.removeprefix("unypkg/").split("/", 1)[0]
                    if dep and dep != cur_p:
                        rdep_down[dep].add(cur_p)
    return {k: sorted(v) for k, v in rdep_down.items()}


def build_graph(
    buds: dict[str, list[str]], include_external: bool = True
) -> tuple[set[str], dict[str, list[str]], dict[str, list[str]]]:
    """Return (nodes, upstream_deps, downstream_dependents)."""
    nodes: set[str] = set(buds.keys())
    upstream: dict[str, list[str]] = {}
    downstream: dict[str, list[str]] = defaultdict(list)

    for pkg, deps in buds.items():
        filtered = [d for d in deps if include_external or d in buds]
        upstream[pkg] = filtered
        if include_external:
            nodes.update(filtered)
        for dep in filtered:
            downstream[dep].append(pkg)

    for node in nodes:
        upstream.setdefault(node, [])
        downstream.setdefault(node, [])

    return nodes, upstream, dict(downstream)


def topo_tiers(
    nodes: set[str], upstream: dict[str, list[str]], buds_only: set[str] | None = None
) -> list[list[str]]:
    """Compute Kahn's topological tiers (tier 0 has no in-graph dependencies)."""
    active = buds_only if buds_only is not None else nodes
    indegree: dict[str, int] = {}
    rev: dict[str, list[str]] = defaultdict(list)

    for n in active:
        deps = [d for d in upstream.get(n, []) if d in active]
        indegree[n] = len(deps)
        for d in deps:
            rev[d].append(n)

    queue = deque(sorted(n for n, deg in indegree.items() if deg == 0))
    tiers: list[list[str]] = []
    visited = 0

    while queue:
        tier = list(queue)
        queue.clear()
        tiers.append(tier)
        visited += len(tier)
        next_ready: list[str] = []
        for u in tier:
            for v in rev.get(u, []):
                indegree[v] -= 1
                if indegree[v] == 0:
                    next_ready.append(v)
        for v in sorted(next_ready):
            queue.append(v)

    if visited != len(active):
        cyclic = sorted(n for n, deg in indegree.items() if deg > 0)
        raise ValueError(f"Dependency cycle detected among: {', '.join(cyclic)}")
    return tiers


def collect_cone(
    start: str,
    upstream: dict[str, list[str]],
    downstream: dict[str, list[str]],
    direction: str,
) -> tuple[set[str], list[tuple[str, str]]]:
    """Collect reachable nodes and directed edges (dep -> pkg) around start."""
    nodes: set[str] = {start}
    edges: set[tuple[str, str]] = set()

    if direction in ("upstream", "both"):
        q = deque([start])
        seen = {start}
        while q:
            cur = q.popleft()
            for dep in upstream.get(cur, []):
                edges.add((dep, cur))
                nodes.add(dep)
                if dep not in seen:
                    seen.add(dep)
                    q.append(dep)

    if direction in ("downstream", "both"):
        q = deque([start])
        seen = {start}
        while q:
            cur = q.popleft()
            for child in downstream.get(cur, []):
                edges.add((cur, child))
                nodes.add(child)
                if child not in seen:
                    seen.add(child)
                    q.append(child)

    return nodes, sorted(edges)


def _mermaid_id(name: str) -> str:
    return "n_" + re.sub(r"[^a-zA-Z0-9_]", "_", name)


def render_mermaid(
    pkg: str,
    buds: dict[str, list[str]],
    upstream: dict[str, list[str]],
    downstream: dict[str, list[str]],
    idx_versions: dict[str, list[str]],
    direction: str,
) -> str:
    """Render a Mermaid flowchart LR for a single bud's dependency cone."""
    nodes, edges = collect_cone(pkg, upstream, downstream, direction)
    lines = ["flowchart LR"]

    for n in sorted(nodes):
        nid = _mermaid_id(n)
        if n in idx_versions:
            label = f"{n} ({idx_versions[n][-1]})"
        else:
            label = n
        if n == pkg:
            lines.append(f'    {nid}["{label}"]:::focus')
        elif n in buds:
            lines.append(f'    {nid}["{label}"]:::bud')
        else:
            lines.append(f'    {nid}["{label}"]:::base')

    for src, dst in edges:
        lines.append(f"    {_mermaid_id(src)} --> {_mermaid_id(dst)}")

    lines.append("    classDef focus fill:#2563eb,stroke:#1d4ed8,color:#ffffff,stroke-width:2px")
    lines.append("    classDef bud fill:#ecfdf5,stroke:#10b981,color:#065f46")
    lines.append("    classDef base fill:#f3f4f6,stroke:#9ca3af,color:#374151")
    return "\n".join(lines)


def render_dot(
    nodes: set[str],
    edges: list[tuple[str, str]],
    buds: dict[str, list[str]],
    idx_versions: dict[str, list[str]],
    focus_pkg: str | None = None,
) -> str:
    """Render Graphviz DOT format for the full tree or a subgraph."""
    lines = [
        "digraph unypkg {",
        '    rankdir="LR";',
        '    node [shape=box, style="rounded,filled", fontname="sans-serif", fontsize=10];',
        '    edge [color="#6b7280"];',
    ]

    for n in sorted(nodes):
        label = f"{n}\\n{idx_versions[n][-1]}" if n in idx_versions else n
        if focus_pkg and n == focus_pkg:
            attrs = f'label="{label}", fillcolor="#dbeafe", color="#2563eb", penwidth=2'
        elif n in idx_versions:
            attrs = f'label="{label}", fillcolor="#d1fae5", color="#059669"'
        elif n in buds:
            attrs = f'label="{label}", fillcolor="#fef3c7", color="#d97706"'
        else:
            attrs = f'label="{label}", fillcolor="#f3f4f6", color="#9ca3af"'
        lines.append(f'    "{n}" [{attrs}];')

    for src, dst in sorted(edges):
        lines.append(f'    "{src}" -> "{dst}";')

    lines.append("}")
    return "\n".join(lines)


def render_mermaid_tiers(
    tiers: list[list[str]],
    idx_versions: dict[str, list[str]],
) -> str:
    """Render a left-to-right GitHub-Actions-style Mermaid pipeline grouped by topological tier."""
    lines = [
        "flowchart LR",
        "    classDef harvested fill:#d1fae5,stroke:#059669,color:#065f46;",
        "    classDef pending fill:#fef3c7,stroke:#d97706,color:#92400e;",
    ]
    nonempty_ids: list[str] = []
    for idx, tier in enumerate(tiers):
        if not tier:
            continue
        sg_id = f"T{idx}"
        nonempty_ids.append(sg_id)
        lines.append(f'    subgraph {sg_id}["Tier {idx} ({len(tier)})"]')
        lines.append("        direction TB")
        for pkg in tier:
            nid = re.sub(r"[^a-zA-Z0-9_]", "_", pkg)
            if pkg in idx_versions:
                label = f"{pkg}<br/>{idx_versions[pkg][-1]}"
                cls = "harvested"
            else:
                label = pkg
                cls = "pending"
            lines.append(f'        {nid}["{label}"]:::{cls}')
        lines.append("    end")

    for prev_id, next_id in zip(nonempty_ids, nonempty_ids[1:]):
        lines.append(f"    {prev_id} --> {next_id}")
    return "\n".join(lines)


def render_json(
    nodes: set[str],
    edges: list[tuple[str, str]],
    buds: dict[str, list[str]],
    upstream: dict[str, list[str]],
    downstream: dict[str, list[str]],
    idx_versions: dict[str, list[str]],
    tiers: list[list[str]],
) -> str:
    """Render structured JSON with nodes, edges, and topological build tiers."""
    payload = {
        "nodes": [
            {
                "id": n,
                "kind": "bud" if n in buds else "base",
                "harvested": idx_versions.get(n, []),
                "bdeps": upstream.get(n, []),
                "rdependents": downstream.get(n, []),
            }
            for n in sorted(nodes)
        ],
        "edges": [{"from": src, "to": dst} for src, dst in sorted(edges)],
        "tiers": tiers,
    }
    return json.dumps(payload, indent=2)


def main() -> int:
    parser = argparse.ArgumentParser(description="Analyze and visualize the unypkg bud DAG.")
    parser.add_argument("--buds-dir", default="bloom", help="Path to bloom directory (default: bloom)")
    parser.add_argument("--idx", default="harvest/fresh-fruits.idx", help="Path to fresh-fruits.idx")
    parser.add_argument(
        "--format",
        choices=["dot", "mermaid", "json", "tsort", "tiers", "downstream"],
        default="tiers",
        help="Output format",
    )
    parser.add_argument("--pkg", default="", help="Target package (required for mermaid and downstream)")
    parser.add_argument(
        "--direction",
        choices=["upstream", "downstream", "both"],
        default="both",
        help="Subgraph traversal direction when --pkg is set",
    )
    parser.add_argument(
        "--buds-only",
        action="store_true",
        help="Exclude base/external packages that do not have a flower under bloom/",
    )
    parser.add_argument("-o", "--output", default="", help="Write output to file instead of stdout")
    args = parser.parse_args()

    buds = load_buds(args.buds_dir)
    idx_versions = load_idx_versions(args.idx)
    nodes, upstream, downstream = build_graph(buds, include_external=not args.buds_only)

    if args.format == "mermaid":
        if args.pkg:
            if args.pkg not in nodes:
                print(f"ERROR: Unknown package: {args.pkg}", file=sys.stderr)
                return 2
            out = render_mermaid(args.pkg, buds, upstream, downstream, idx_versions, args.direction)
        else:
            tiers = topo_tiers(nodes, upstream, buds_only=None if not args.buds_only else set(buds.keys()))
            out = render_mermaid_tiers(tiers, idx_versions)
    elif args.format == "downstream":
        if not args.pkg:
            print("ERROR: --format downstream requires --pkg <name>.", file=sys.stderr)
            return 2
        sub_nodes, _ = collect_cone(args.pkg, upstream, downstream, "downstream")
        sub_nodes.discard(args.pkg)
        tiers = topo_tiers(nodes, upstream, buds_only=sub_nodes)
        out = "\n".join(pkg for tier in tiers for pkg in tier)
    elif args.format == "tsort":
        tiers = topo_tiers(nodes, upstream, buds_only=set(buds.keys()))
        out = "\n".join(pkg for tier in tiers for pkg in tier)
    elif args.format == "tiers":
        tiers = topo_tiers(nodes, upstream, buds_only=set(buds.keys()))
        out = "\n".join(f"tier {i}: {' '.join(tier)}" for i, tier in enumerate(tiers))
    elif args.format == "dot":
        if args.pkg:
            if args.pkg not in nodes:
                print(f"ERROR: Unknown package: {args.pkg}", file=sys.stderr)
                return 2
            sub_nodes, sub_edges = collect_cone(args.pkg, upstream, downstream, args.direction)
            out = render_dot(sub_nodes, sub_edges, buds, idx_versions, focus_pkg=args.pkg)
        else:
            all_edges = [(dep, pkg) for pkg, deps in upstream.items() for dep in deps]
            out = render_dot(nodes, all_edges, buds, idx_versions)
    else:  # json
        all_edges = [(dep, pkg) for pkg, deps in upstream.items() for dep in deps]
        tiers = topo_tiers(nodes, upstream, buds_only=set(buds.keys()))
        out = render_json(nodes, all_edges, buds, upstream, downstream, idx_versions, tiers)

    if args.output:
        os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
        with open(args.output, "w", encoding="utf-8") as fh:
            fh.write(out + "\n")
    else:
        print(out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
