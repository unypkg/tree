#!/usr/bin/env bash
set -euo pipefail

# Stateless Ready-Frontier Scheduler & Serialized Harvest Manager for unypkg/tree.
# Zero manual tiers: derives dependency order from uny_bdeps in bloom/**/flower.sh,
# harvests completed fruit-stanza-* artifacts from Grow Fruit in one atomic commit,
# and dispatches up to max_concurrent independent grow-fruit.yml runs.

do_harvest=0
do_schedule=0
do_status=0
dry_run=0
retry_failed=0
max_concurrent=16
target_filter=""
status_json=""
workflow_file="grow-fruit.yml"
run_limit=100

usage() {
    cat <<'EOF'
Usage: tend/gardener.sh [options]

Options:
  --harvest             Harvest completed fruit-stanza-* artifacts into harvest/*.idx
  --schedule            Compute Ready Frontier and dispatch grow-fruit.yml runs
  --status              Show graph and Ready Frontier status (no commits, no dispatches)
  --status-json <path>  Write compact DAG status snapshot JSON for the static web dashboard
  --dry-run             Simulate harvest and dispatch without pushing or triggering CI
  --max-concurrent N    Max concurrent in-flight Grow Fruit runs (default: 16)
  --retry-failed        Ignore anti-loop failure guard and re-dispatch failed packages
  --filter <csv>        Comma-separated list of buds/packages to consider for scheduling
  --limit N             Number of recent Grow Fruit runs to inspect (default: 100)
  -h, --help            Show this help message

If neither --harvest, --schedule, nor --status is given, both --harvest and --schedule run.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --harvest)
            do_harvest=1
            shift
            ;;
        --schedule)
            do_schedule=1
            shift
            ;;
        --status)
            do_status=1
            shift
            ;;
        --status-json)
            status_json="${2:-}"
            if [[ -z $status_json ]]; then
                echo "ERROR: --status-json requires an output path." >&2
                exit 2
            fi
            shift 2
            ;;
        --dry-run)
            dry_run=1
            shift
            ;;
        --retry-failed)
            retry_failed=1
            shift
            ;;
        --max-concurrent)
            max_concurrent="${2:-}"
            if [[ ! $max_concurrent =~ ^[0-9]+$ || $max_concurrent -lt 1 ]]; then
                echo "ERROR: --max-concurrent requires a positive integer." >&2
                exit 2
            fi
            shift 2
            ;;
        --filter)
            target_filter="${2:-}"
            shift 2
            ;;
        --limit)
            run_limit="${2:-}"
            if [[ ! $run_limit =~ ^[0-9]+$ || $run_limit -lt 1 ]]; then
                echo "ERROR: --limit requires a positive integer." >&2
                exit 2
            fi
            shift 2
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            echo "ERROR: Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ $do_harvest -eq 0 && $do_schedule -eq 0 && $do_status -eq 0 ]]; then
    do_harvest=1
    do_schedule=1
fi
if [[ $do_status -eq 1 && $do_harvest -eq 0 && $do_schedule -eq 0 ]]; then
    dry_run=1
    do_schedule=1
fi

tmpdir="$(mktemp -d)"
sign_key_file=""
cleanup() {
    rm -rf "$tmpdir"
    if [[ -n $sign_key_file ]]; then
        rm -f "$sign_key_file"
    fi
}
trap cleanup EXIT

emit_summary() {
    local content="$1"
    printf '%s\n' "$content"
    if [[ -n ${GITHUB_STEP_SUMMARY:-} ]]; then
        printf '%s\n' "$content" >>"$GITHUB_STEP_SUMMARY"
    fi
}

# Fetch recent Grow Fruit runs if gh is available and authenticated.
runs_json="${tmpdir}/runs.json"
if command -v gh >/dev/null 2>&1 && gh run list --workflow "$workflow_file" --limit "$run_limit" \
    --json databaseId,displayTitle,status,conclusion,createdAt,headSha >"$runs_json" 2>/dev/null; then
    :
else
    echo "[]" >"$runs_json"
    echo "NOTE: gh run list unavailable; proceeding with empty run history." >&2
fi

# Optional stateless rebuild-after watermark (harvest/rebuild-after, ISO-8601 UTC)
rebuild_after_epoch=0
if [[ -f harvest/rebuild-after ]]; then
    rebuild_after_epoch="$(
        python3 - harvest/rebuild-after <<'PY'
import datetime, sys

raw = ""
with open(sys.argv[1], encoding="utf-8") as fh:
    for line in fh:
        ln = line.split("#", 1)[0].strip()
        if ln:
            raw = ln
            break
if raw:
    try:
        dt = datetime.datetime.fromisoformat(raw.replace("Z", "+00:00"))
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=datetime.timezone.utc)
        print(int(dt.timestamp()))
    except ValueError:
        print(f"WARNING: Invalid ISO-8601 timestamp in {sys.argv[1]}: {raw!r}", file=sys.stderr)
        print(0)
else:
    print(0)
PY
    )"
    rebuild_after_epoch="${rebuild_after_epoch:-0}"
fi

# ---------------------------------------------------------------------------
# Phase 1: Serialized Harvest (--harvest)
# ---------------------------------------------------------------------------
harvest_report="Skipped"
harvested_count=0
recent_harvests_file="${tmpdir}/recent_harvests.txt"
: >"$recent_harvests_file"

if [[ $do_harvest -eq 1 ]]; then
    candidate_runs="${tmpdir}/harvest_candidates.tsv"
    python3 - "$runs_json" "$rebuild_after_epoch" "harvest/fresh-fruits.idx" >"$candidate_runs" <<'PY'
import collections, datetime, json, re, sys

runs = json.load(open(sys.argv[1], encoding="utf-8"))
rebuild_after_epoch = int(sys.argv[2])

# Pre-index fresh-fruits.idx timestamps so already-harvested runs are skipped BEFORE gh run download.
fresh_max_t = collections.defaultdict(int)
try:
    text = open(sys.argv[3], encoding="utf-8").read().strip()
except OSError:
    text = ""
for block in text.split("\n\n"):
    p = ""
    t = 0
    for line in block.splitlines():
        if line.startswith("P:"):
            p = line[2:].strip()
        elif line.startswith("t:"):
            raw = line[2:].strip()
            if raw.isdigit():
                t = int(raw)
    if p and t > fresh_max_t[p]:
        fresh_max_t[p] = t

for r in runs:
    if r.get("status") != "completed" or r.get("conclusion") != "success":
        continue
    title = r.get("displayTitle") or ""
    if "[dry-run]" in title:
        continue
    m = re.match(r"^Grow Fruit:\s*(.+?)\s*$", title)
    if not m:
        m = re.match(r"^Grow Fruit \((.+?)\)\s*$", title)
    bud = m.group(1) if m else ""
    if not bud or bud == "manual":
        continue
    created = r.get("createdAt") or ""
    created_epoch = 0
    if created:
        try:
            dt = datetime.datetime.fromisoformat(created.replace("Z", "+00:00"))
            if dt.tzinfo is None:
                dt = dt.replace(tzinfo=datetime.timezone.utc)
            created_epoch = int(dt.timestamp())
        except ValueError:
            created_epoch = 0
    if rebuild_after_epoch > 0 and created_epoch > 0 and created_epoch < rebuild_after_epoch:
        continue
    # For non-slotted buds, if fresh-fruits.idx already has an entry harvested at or after
    # this run started, this run's stanza (or a newer one) is already merged.
    if "/" not in bud and created_epoch > 0 and fresh_max_t.get(bud, 0) >= created_epoch:
        continue
    print(f"{r['databaseId']}\t{bud}\t{r.get('headSha','')}")
PY

    stanza_dir="${tmpdir}/stanzas"
    mkdir -p "$stanza_dir"
    declare -a merge_stanzas=()
    declare -a merged_labels=()

    while IFS=$'\t' read -r run_id bud _head_sha; do
        [[ -n $run_id ]] || continue
        art_out="${stanza_dir}/${run_id}"
        mkdir -p "$art_out"
        if ! gh run download "$run_id" --pattern "fruit-stanza-*" --dir "$art_out" >/dev/null 2>&1; then
            rm -rf "$art_out"
            continue
        fi
        while IFS= read -r st_file; do
            [[ -f $st_file ]] || continue
            need_merge="$(
                python3 - "$st_file" "harvest/fresh-fruits.idx" "harvest/stored-fruits.idx" <<'PY'
import sys

def parse_stanzas(path):
    try:
        text = open(path, encoding="utf-8").read().strip()
    except OSError:
        return []
    out = []
    for block in text.split("\n\n"):
        d = {}
        for line in block.splitlines():
            if ":" in line:
                k, v = line.split(":", 1)
                d[k.strip()] = v.strip()
        if "P" in d and "V" in d:
            out.append(d)
    return out

def to_epoch(stanza):
    raw = stanza.get("t", "")
    return int(raw) if raw.isdigit() else 0

def already_merged(incoming, existing):
    key = (incoming["P"], incoming["V"])
    cur = existing.get(key)
    if cur is None:
        return False
    inc_h = incoming.get("H", "")
    cur_h = cur.get("H", "")
    if inc_h and cur_h and inc_h == cur_h:
        return True
    return to_epoch(cur) >= to_epoch(incoming)

fresh = {(s["P"], s["V"]): s for s in parse_stanzas(sys.argv[2])}
stored = {(s["P"], s["V"]): s for s in parse_stanzas(sys.argv[3])}
incoming = parse_stanzas(sys.argv[1])
missing = [
    f"{s['P']}/{s['V']}"
    for s in incoming
    if not already_merged(s, fresh) and not already_merged(s, stored)
]
if missing:
    print(" ".join(missing))
PY
            )"
            if [[ -n $need_merge ]]; then
                merge_stanzas+=("$st_file")
                merged_labels+=("$need_merge")
            fi
        done < <(find "$art_out" -type f -name "stanza.idx" | sort)
    done <"$candidate_runs"

    if [[ ${#merge_stanzas[@]} -eq 0 ]]; then
        harvest_report="Up to date (0 new stanzas to merge)"
    elif [[ $dry_run -eq 1 ]]; then
        harvested_count="${#merged_labels[@]}"
        harvest_report="Dry-run: would merge ${harvested_count} stanza(s): ${merged_labels[*]}"
    else
        if [[ -n ${UNY_SIGN_SECRET_KEY:-} ]]; then
            if ! command -v rsign >/dev/null 2>&1; then
                cargo install rsign2 --locked
            fi
            sign_key_file="$(mktemp)"
            chmod 600 "$sign_key_file"
            printf '%s\n' "$UNY_SIGN_SECRET_KEY" >"$sign_key_file"
        fi

        merge_args=(--merge "${merge_stanzas[@]}" --out harvest/stored-fruits.idx --fresh-out harvest/fresh-fruits.idx)
        if [[ -n $sign_key_file ]]; then
            merge_args+=(--sign-key "$sign_key_file")
        fi

        ./tend/harvest.py "${merge_args[@]}"

        if [[ -n $sign_key_file ]]; then
            pubkey=""
            for cand in "${UNY_KEYS_DIR:-}/current.pub" _unypkg/keys/current.pub /uny/pkg/unypkg/keys/current.pub ../unypkg/keys/current.pub; do
                if [[ -n $cand && -f $cand ]]; then
                    pubkey="$cand"
                    break
                fi
            done
            if [[ -n $pubkey ]]; then
                rsign verify harvest/fresh-fruits.idx -p "$pubkey" -x harvest/fresh-fruits.idx.minisig >/dev/null
                rsign verify harvest/stored-fruits.idx -p "$pubkey" -x harvest/stored-fruits.idx.minisig >/dev/null
                echo "Verified SLH-DSA signatures on harvest/fresh-fruits.idx and harvest/stored-fruits.idx"
            fi
        fi

        git add harvest/fresh-fruits.idx harvest/stored-fruits.idx
        if [[ -f harvest/fresh-fruits.idx.minisig ]]; then
            git add harvest/fresh-fruits.idx.minisig
        fi
        if [[ -f harvest/stored-fruits.idx.minisig ]]; then
            git add harvest/stored-fruits.idx.minisig
        fi

        if git diff --cached --quiet; then
            harvest_report="No index diff after merge"
        else
            label_list="$(printf '%s\n' "${merged_labels[@]}" | tr ' ' '\n' | sort -u | paste -sd, -)"
            printf '%s\n' "${merged_labels[@]}" | tr ' ' '\n' | sort -u >"$recent_harvests_file"
            harvested_count="$(wc -l <"$recent_harvests_file" | tr -d ' ')"
            git config user.name "uny-auto"
            git config user.email "uny-auto@unyqly.com"
            git commit -m "chore(harvest): merge ${harvested_count} freshly grown fruit(s): ${label_list}"
            git push origin HEAD:main
            harvest_report="Merged & pushed ${harvested_count} fruit(s): \`${label_list}\`"

            # One-way tree -> root trunk refresh if any newly harvested package is in assortments/trunk.fruits
            if [[ -f assortments/trunk.fruits && -f tend/lib-assortment.sh ]]; then
                trunk_pkgs="$(
                    # shellcheck disable=SC1091
                    . tend/lib-assortment.sh
                    uny_assortment_pkgs assortments/trunk.fruits
                )"
                trunk_changed="$(
                    printf '%s\n' "${merged_labels[@]}" |
                        tr ' ' '\n' |
                        awk -v tp="$trunk_pkgs" '
                            BEGIN {
                                n = split(tp, arr, "\n")
                                for (i = 1; i <= n; i++) {
                                    if (arr[i] != "") want[arr[i]] = 1
                                }
                            }
                            {
                                sub(/[:\/].*/, "")
                                if ($0 != "" && ($0 in want) && !seen[$0]++) print $0
                            }
                        ' | sort | paste -sd' ' -
                )"
                if [[ -n $trunk_changed ]]; then
                    if [[ -n ${GH_TOKEN:-} ]]; then
                        gh workflow run 3-grow-trunk.yaml --repo unypkg/root --ref main
                        echo "Dispatched 3-grow-trunk.yaml on unypkg/root@main for: ${trunk_changed}"
                        harvest_report="${harvest_report}; dispatched \`3-grow-trunk.yaml\` for \`${trunk_changed}\`"
                    else
                        echo "WARNING: GH_TOKEN not set; skipping 3-grow-trunk.yaml dispatch for: ${trunk_changed}" >&2
                        harvest_report="${harvest_report}; skipped trunk refresh (GH_TOKEN unset) for \`${trunk_changed}\`"
                    fi
                else
                    echo "No assortments/trunk.fruits packages harvested; skipping trunk refresh."
                fi
            fi
        fi
    fi
fi

if [[ $do_schedule -eq 0 ]]; then
    emit_summary "## Gardener Harvest
- ${harvest_report}"
    exit 0
fi

# ---------------------------------------------------------------------------
# Phase 2: Dependency Graph, Ready Frontier & Dispatch (--schedule)
# ---------------------------------------------------------------------------
dispatch_file="${tmpdir}/dispatch.tsv"
report_file="${tmpdir}/report.md"
status_json_tmp="${tmpdir}/status.json"
head_sha="$(git rev-parse HEAD 2>/dev/null || echo "")"

python3 - "$runs_json" "$max_concurrent" "$retry_failed" "$target_filter" "$dry_run" "$harvest_report" "$dispatch_file" "$report_file" "$status_json_tmp" "$head_sha" "$recent_harvests_file" <<'PY'
import collections
import datetime
import glob
import hashlib
import json
import os
import re
import subprocess
import sys

(
    runs_path,
    max_conc_s,
    retry_s,
    filter_raw,
    dry_run_s,
    harvest_report,
    dispatch_out,
    report_out,
    status_json_out,
    head_sha,
    recent_harvests_path,
) = sys.argv[1:12]
max_concurrent = int(max_conc_s)
retry_failed = retry_s == "1"
dry_run = dry_run_s == "1"
filter_set = {tok.strip() for tok in re.split(r"[\s,]+", filter_raw.strip()) if tok.strip()}


def parse_stanzas(path):
    try:
        text = open(path, encoding="utf-8").read().strip()
    except OSError:
        return []
    out = []
    for block in text.split("\n\n"):
        d = {}
        for line in block.splitlines():
            if ":" in line:
                k, v = line.split(":", 1)
                d[k.strip()] = v.strip()
        if "P" in d and "V" in d:
            out.append(d)
    return out


def parse_flower_bdeps(path):
    text = open(path, encoding="utf-8").read()
    m_pkg = re.search(r'^\s*pkgname\s*=\s*["\']?([^"\'\s#]+)', text, re.M)
    pkg = m_pkg.group(1) if m_pkg else ""
    m_bdeps = re.search(r"^\s*(?:uny_bdeps|UNY_BDEPS)\s*=\s*\((.*?)\)", text, re.M | re.S)
    bdeps = []
    if m_bdeps:
        raw = re.sub(r"#.*", "", m_bdeps.group(1))
        for tok in re.findall(r'["\']?([^\s"\']+)["\']?', raw):
            dep = tok.split("/", 1)[0].split(":", 1)[0].strip()
            if dep:
                bdeps.append(dep)
    return pkg, bdeps


def upstream_ver(ver_rev):
    if "-" in ver_rev:
        return ver_rev.rsplit("-", 1)[0]
    return ver_rev


def matches_series(ver, series, exclude_series):
    if series:
        return ver == series or ver.startswith(series + ".")
    for ex in exclude_series:
        if ver == ex or ver.startswith(ex + "."):
            return False
    return True


def git_last_epoch(paths):
    cmd = ["git", "log", "-n", "1", "--format=%ct", "--"] + paths
    try:
        out = subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL).strip()
        return int(out) if out else 0
    except Exception:
        return 0


# 1. Discover all bloom flowers (top-level and slotted)
flowers = {}  # bud -> dict
top_dirs = set()
all_paths = sorted(glob.glob("bloom/*/*/flower.sh")) + sorted(glob.glob("bloom/*/*/*/flower.sh"))
for fp in all_paths:
    rel = fp[len("bloom/"):]
    parts = rel.split("/")
    if len(parts) == 3:
        # bloom/<c>/<pkg>/flower.sh
        bud = parts[1]
        top_dirs.add(bud)
        flowers[bud] = {
            "bud": bud,
            "pkg": parts[1],
            "series": "",
            "exclude_series": [],
            "flower_path": fp,
            "flower_dir": os.path.dirname(fp),
        }
    elif len(parts) == 4:
        # bloom/<c>/<pkg>/<series>/flower.sh
        bud = f"{parts[1]}/{parts[2]}"
        flowers[bud] = {
            "bud": bud,
            "pkg": parts[1],
            "series": parts[2],
            "exclude_series": [],
            "flower_path": fp,
            "flower_dir": os.path.dirname(fp),
        }

for bud, info in flowers.items():
    if info["series"] and info["pkg"] in flowers:
        flowers[info["pkg"]]["exclude_series"].append(info["series"])

# Parse pkgname and uny_bdeps (inheriting from parent flower for slotted wrappers)
for bud, info in flowers.items():
    pkg, bdeps = parse_flower_bdeps(info["flower_path"])
    if info["series"] and info["pkg"] in flowers:
        parent_pkg, parent_bdeps = parse_flower_bdeps(flowers[info["pkg"]]["flower_path"])
        pkg = pkg or parent_pkg
        if not bdeps:
            bdeps = parent_bdeps
    info["pkg"] = pkg or info["pkg"]
    # Deduplicate and drop self-references
    seen = set()
    norm_deps = []
    for d in bdeps:
        if d == info["pkg"] or d == bud or d in seen:
            continue
        seen.add(d)
        norm_deps.append(d)
    info["bdeps"] = norm_deps

# 2. Load pollen.idx and fresh-fruits.idx
pollen_by_pkg = collections.defaultdict(list)
for s in parse_stanzas("harvest/pollen.idx"):
    pollen_by_pkg[s["P"]].append(s)

fresh_by_pkg = collections.defaultdict(list)
for s in parse_stanzas("harvest/fresh-fruits.idx"):
    fresh_by_pkg[s["P"]].append(s)

# Compute shared tend file hashes/epochs once
shared_tend_files = [p for p in ("tend/pollinate.sh", "tend/grow-fruit.sh") if os.path.isfile(p)]
shared_tend_bytes = b"".join(open(p, "rb").read() for p in shared_tend_files)
shared_tend_epoch = git_last_epoch(shared_tend_files)

# Optional stateless rebuild-after watermark (harvest/rebuild-after, ISO-8601 UTC)
rebuild_after_path = "harvest/rebuild-after"
rebuild_after_str = ""
rebuild_after_epoch = 0
rebuild_after_commit_epoch = 0
if os.path.isfile(rebuild_after_path):
    with open(rebuild_after_path, encoding="utf-8") as rbf:
        for raw_line in rbf:
            ln = raw_line.split("#", 1)[0].strip()
            if ln:
                rebuild_after_str = ln
                break
    if rebuild_after_str:
        try:
            dt = datetime.datetime.fromisoformat(rebuild_after_str.replace("Z", "+00:00"))
            if dt.tzinfo is None:
                dt = dt.replace(tzinfo=datetime.timezone.utc)
            rebuild_after_epoch = int(dt.timestamp())
        except ValueError:
            print(f"WARNING: Invalid ISO-8601 timestamp in {rebuild_after_path}: {rebuild_after_str!r}", file=sys.stderr)
            rebuild_after_str = ""
    rebuild_after_commit_epoch = git_last_epoch([rebuild_after_path])

# 3. Desired vs Actual per bud
# Build lookup map: bare pkg -> list of buds providing it
pkg_to_buds = collections.defaultdict(list)
for bud, info in flowers.items():
    if not info["series"]:
        pkg_to_buds[info["pkg"]].append(bud)

external_deps = set()
outdated = {}
up_to_date = set()

for bud, info in sorted(flowers.items()):
    pkg = info["pkg"]
    series = info["series"]
    ex = info["exclude_series"]

    p_cands = [s for s in pollen_by_pkg.get(pkg, []) if matches_series(s["V"], series, ex)]
    f_cands = [s for s in fresh_by_pkg.get(pkg, []) if matches_series(upstream_ver(s["V"]), series, ex)]

    p_entry = p_cands[-1] if p_cands else None
    f_entry = f_cands[-1] if f_cands else None

    desired_ver = p_entry["V"] if p_entry else ""
    desired_commit = p_entry.get("C", "") if p_entry else ""
    pollen_epoch = int(p_entry.get("t", "0")) if (p_entry and p_entry.get("t", "").isdigit()) else 0

    built_ver_rev = f_entry["V"] if f_entry else ""
    built_ver = upstream_ver(built_ver_rev) if built_ver_rev else ""
    built_commit = f_entry.get("C", "") if f_entry else ""
    fruit_epoch = int(f_entry.get("t", "0")) if (f_entry and f_entry.get("t", "").isdigit()) else 0

    h = hashlib.sha256()
    h.update(open(info["flower_path"], "rb").read())
    if p_entry:
        h.update(json.dumps(p_entry, sort_keys=True).encode("utf-8"))
    h.update(shared_tend_bytes)

    info["desired_ver"] = desired_ver
    info["built_ver_rev"] = built_ver_rev
    info["pollen_epoch"] = pollen_epoch
    info["fruit_epoch"] = fruit_epoch
    info["provides"] = set(f_entry.get("provides", "").split()) if f_entry else set()
    info["needs"] = sorted(set(f_entry.get("needs", "").split())) if f_entry else []
    info["input_hash"] = h.hexdigest()[:16]

    is_outdated = False
    reason = ""
    if not f_entry:
        is_outdated = True
        reason = f"missing (desired {desired_ver or 'unknown'})"
    elif desired_ver and built_ver != desired_ver:
        is_outdated = True
        reason = f"version {built_ver_rev} -> {desired_ver}"
    elif desired_commit and built_commit and built_commit != desired_commit:
        is_outdated = True
        reason = f"commit {built_commit[:7]} -> {desired_commit[:7]}"
    elif rebuild_after_epoch > 0 and fruit_epoch < rebuild_after_epoch:
        is_outdated = True
        reason = f"rebuild-after {rebuild_after_str}"

    if is_outdated:
        outdated[bud] = reason
    else:
        up_to_date.add(bud)

# 4. Build graph over buds & detect cycles + external deps
upstream = {}
downstream = collections.defaultdict(set)
for bud, info in flowers.items():
    deps = set()
    for d in info["bdeps"]:
        if d in flowers:
            deps.add(d)
            downstream[d].add(bud)
        elif d in pkg_to_buds:
            for tb in pkg_to_buds[d]:
                deps.add(tb)
                downstream[tb].add(bud)
        else:
            external_deps.add(d)
    upstream[bud] = deps

# 4b. Automatic SONAME ABI-breakage detection (with anti-loop guard: fruit_epoch < max_upstream_t).
active_provides = set()
for bud in up_to_date:
    active_provides.update(flowers[bud]["provides"])

abi_breaks = {}
for bud in sorted(up_to_date):
    info = flowers[bud]
    if not info["needs"]:
        continue
    if not any(flowers[u]["provides"] for u in upstream[bud]):
        continue
    max_up_t = max((flowers[u]["fruit_epoch"] for u in upstream[bud]), default=0)
    if max_up_t <= 0 or info["fruit_epoch"] >= max_up_t:
        continue
    missing_so = [so for so in info["needs"] if so not in active_provides]
    if missing_so:
        abi_breaks[bud] = f"abi_break (missing {','.join(missing_so)})"

for bud, reason in abi_breaks.items():
    up_to_date.discard(bud)
    outdated[bud] = reason

# Cycle detection (Kahn)
indeg = {b: len(upstream[b]) for b in flowers}
q = collections.deque(b for b, c in indeg.items() if c == 0)
visited = 0
while q:
    u = q.popleft()
    visited += 1
    for v in downstream.get(u, ()):
        indeg[v] -= 1
        if indeg[v] == 0:
            q.append(v)
cycles = sorted(b for b, c in indeg.items() if c > 0)

# Transitive downstream count per bud
def trans_downstream(node):
    seen = set()
    stack = list(downstream.get(node, ()))
    while stack:
        cur = stack.pop()
        if cur in seen:
            continue
        seen.add(cur)
        stack.extend(downstream.get(cur, ()))
    return len(seen)

priority = {b: trans_downstream(b) for b in flowers}

# 5. Parse run history for in-flight & anti-loop failure guard
runs = json.load(open(runs_path, encoding="utf-8"))
in_flight = set()
latest_in_flight_run = {}  # bud -> run_id
latest_terminal = {}  # bud -> (epoch, conclusion, headSha, run_id)

for r in runs:
    title = r.get("displayTitle") or ""
    if "[dry-run]" in title:
        continue
    m = re.match(r"^Grow Fruit:\s*(.+?)\s*$", title)
    if not m:
        m = re.match(r"^Grow Fruit \((.+?)\)\s*$", title)
    if not m:
        continue
    bud = m.group(1)
    if bud == "manual":
        continue
    status = r.get("status") or ""
    rid = r.get("databaseId")
    if status in ("queued", "in_progress", "waiting", "requested", "pending"):
        in_flight.add(bud)
        if bud not in latest_in_flight_run and rid is not None:
            latest_in_flight_run[bud] = int(rid)
        continue
    if status == "completed":
        created = r.get("createdAt") or ""
        try:
            dt = datetime.datetime.fromisoformat(created.replace("Z", "+00:00"))
            epoch = int(dt.timestamp())
        except Exception:
            epoch = 0
        prev = latest_terminal.get(bud)
        if prev is None or epoch > prev[0]:
            latest_terminal[bud] = (epoch, r.get("conclusion") or "", r.get("headSha") or "", int(rid) if rid is not None else None)

failed_blocked = {}
for bud in outdated:
    term = latest_terminal.get(bud)
    if not term:
        continue
    fail_epoch, conclusion, _sha, _rid = term
    if conclusion not in ("failure", "cancelled", "timed_out"):
        continue
    fix_epoch = max(
        git_last_epoch([flowers[bud]["flower_dir"]]),
        shared_tend_epoch,
        flowers[bud]["pollen_epoch"],
        rebuild_after_commit_epoch,
    )
    if fail_epoch >= fix_epoch and not retry_failed:
        failed_blocked[bud] = conclusion

# 6. Compute Ready Frontier & blocked reasons
ready = []
blocked = []
blocked_map = {}
for bud in sorted(outdated):
    if bud in in_flight:
        continue
    if bud in failed_blocked:
        continue
    unmet = sorted(d for d in upstream[bud] if d in outdated)
    if unmet:
        blocked_map[bud] = unmet
        if not filter_set or bud in filter_set or flowers[bud]["pkg"] in filter_set:
            blocked.append((bud, unmet))
    else:
        if not filter_set or bud in filter_set or flowers[bud]["pkg"] in filter_set:
            ready.append(bud)

ready.sort(key=lambda b: (-priority[b], b))
slots = max(0, max_concurrent - len(in_flight))
to_dispatch = ready[:slots]

with open(dispatch_out, "w", encoding="utf-8") as df:
    for bud in to_dispatch:
        df.write(f"{bud}\n")

# 6b. Build compact status.json snapshot
recent_harvests = []
try:
    with open(recent_harvests_path, encoding="utf-8") as rhf:
        recent_harvests = [ln.strip() for ln in rhf if ln.strip()]
except OSError:
    pass

packages_json = []
counts = {
    "total": len(flowers),
    "up_to_date": 0,
    "in_flight": 0,
    "ready": 0,
    "failed": 0,
    "blocked": 0,
}
for bud in sorted(flowers):
    info = flowers[bud]
    if bud in in_flight:
        st = "in_flight"
    elif bud in failed_blocked:
        st = "failed"
    elif bud in blocked_map:
        st = "blocked"
    elif bud in outdated:
        st = "ready"
    else:
        st = "up_to_date"
    counts[st] += 1

    run_id = latest_in_flight_run.get(bud)
    if run_id is None and bud in latest_terminal:
        run_id = latest_terminal[bud][3]
    run_url = f"https://github.com/unypkg/tree/actions/runs/{run_id}" if run_id is not None else None

    packages_json.append({
        "name": bud,
        "desired_ver": info["desired_ver"] or None,
        "built_ver": info["built_ver_rev"] or None,
        "status": st,
        "priority": priority[bud],
        "bdeps": sorted(upstream[bud]),
        "rdeps": sorted(downstream.get(bud, ())),
        "blocking_deps": blocked_map.get(bud, []),
        "run_id": run_id,
        "run_url": run_url,
        "dispatched_now": False,
    })

snapshot = {
    "generated_at": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "repo": "unypkg/tree",
    "head_sha": head_sha,
    "dry_run": dry_run,
    "max_concurrent": max_concurrent,
    "rebuild_after": rebuild_after_str or None,
    "summary": counts,
    "recent_harvests": recent_harvests,
    "packages": packages_json,
}
with open(status_json_out, "w", encoding="utf-8") as sf:
    json.dump(snapshot, sf, separators=(",", ":"))
    sf.write("\n")

# 7. Render Markdown summary
lines = [
    "## Gardener Status",
    "",
    "- **Dashboard:** https://unypkg.github.io/tree/",
    f"- **Harvest:** {harvest_report}",
    f"- **Packages:** {len(flowers)} total | {len(up_to_date)} up-to-date | {len(outdated)} outdated | {len(in_flight)} in-flight | {len(failed_blocked)} failed (awaiting fix)",
    f"- **Concurrency:** max={max_concurrent}, in-flight={len(in_flight)}, open slots={slots}",
]
if rebuild_after_str:
    lines.append(f"- **Rebuild after:** `{rebuild_after_str}`")
if filter_set:
    lines.append(f"- **Filter:** `{', '.join(sorted(filter_set))}`")
if external_deps:
    lines.append(f"- **External (trunk-provided) bdeps:** `{', '.join(sorted(external_deps))}`")
if cycles:
    lines.append(f"- **WARNING — Dependency cycles detected:** `{', '.join(cycles)}`")

lines.extend(["", f"### Ready Frontier ({len(ready)})"])
if ready:
    lines.append("| Bud | Priority (downstream) | Reason | Action |")
    lines.append("| :--- | ---: | :--- | :--- |")
    dispatch_set = set(to_dispatch)
    for b in ready:
        act = ("would dispatch" if dry_run else "dispatch") if b in dispatch_set else "queued (slots full)"
        lines.append(f"| `{b}` | {priority[b]} | {outdated[b]} | {act} |")
else:
    lines.append("_Empty — no outdated packages with all build dependencies satisfied._")

if failed_blocked:
    lines.extend(["", f"### Failed (Awaiting Input Change) ({len(failed_blocked)})"])
    for b in sorted(failed_blocked):
        lines.append(f"- `{b}` ({failed_blocked[b]} — {outdated[b]})")

if blocked:
    lines.extend(["", f"### Blocked on Unmet Dependencies ({len(blocked)})"])
    for b, unmet in blocked[:30]:
        lines.append(f"- `{b}` → waiting on `{', '.join(unmet)}`")
    if len(blocked) > 30:
        lines.append(f"- _...and {len(blocked) - 30} more_")

with open(report_out, "w", encoding="utf-8") as rf:
    rf.write("\n".join(lines) + "\n")
PY

emit_summary "$(cat "$report_file")"

dispatched=0
dispatched_file="${tmpdir}/dispatched.txt"
: >"$dispatched_file"
if [[ $dry_run -eq 0 ]]; then
    while IFS= read -r bud; do
        [[ -n $bud ]] || continue
        echo "Dispatching grow-fruit.yml for: $bud"
        gh workflow run "$workflow_file" --ref main -f bud="$bud"
        printf '%s\n' "$bud" >>"$dispatched_file"
        dispatched=$((dispatched + 1))
        sleep 1
    done <"$dispatch_file"
    if [[ $dispatched -gt 0 ]]; then
        emit_summary "- **Dispatched:** ${dispatched} \`grow-fruit.yml\` run(s)."
    fi
fi

# Persist status.json, immediately marking dispatched packages as in_flight/dispatched_now.
if [[ -n $status_json ]]; then
    mkdir -p "$(dirname "$status_json")"
    if [[ $dispatched -gt 0 ]]; then
        python3 - "$status_json_tmp" "$dispatched_file" "$status_json" <<'PY'
import json, sys

snap = json.load(open(sys.argv[1], encoding="utf-8"))
dispatched = {ln.strip() for ln in open(sys.argv[2], encoding="utf-8") if ln.strip()}
for pkg in snap["packages"]:
    if pkg["name"] in dispatched:
        old = pkg["status"]
        if old != "in_flight":
            snap["summary"][old] = max(0, snap["summary"].get(old, 0) - 1)
            snap["summary"]["in_flight"] = snap["summary"].get("in_flight", 0) + 1
        pkg["status"] = "in_flight"
        pkg["dispatched_now"] = True
with open(sys.argv[3], "w", encoding="utf-8") as out:
    json.dump(snap, out, separators=(",", ":"))
    out.write("\n")
PY
    else
        cp "$status_json_tmp" "$status_json"
    fi
    echo "Wrote status snapshot: ${status_json}"
fi
