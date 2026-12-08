#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2154
set -euo pipefail

# Pre-fetch upstream sources for a bud target (single bud.sh or multi-series directory)
# and save each series' source archive + metadata into <out-dir>/<pkg>-<ver>-<rev>/.

target="${1:-}"
out_dir="${2:-_fetched}"
if [[ -z "$target" ]]; then
    echo "Usage: fetch-bud.sh <bud-target> [out-dir]" >&2
    exit 1
fi

tree_root="$(pwd)"
out_abs="$(mkdir -p "$out_dir" && readlink -f "$out_dir")"

bucket="${target:0:1}"
bucket="${bucket,,}"
bud_base="buds/${bucket}/${target}"
if [[ ! -e "$bud_base" && ! -f "${bud_base}.sh" ]]; then
    bud_base="buds/${target}"
fi

declare -a bud_files=()
if [[ -f "${bud_base}.sh" ]]; then
    bud_files+=("${bud_base}.sh")
elif [[ -d "$bud_base" ]]; then
    [[ -f "${bud_base}/bud.sh" ]] && bud_files+=("${bud_base}/bud.sh")
    for f in "${bud_base}"/*.sh; do
        [[ -f "$f" ]] || continue
        [[ "$(basename "$f")" == "bud.sh" ]] && continue
        bud_files+=("$f")
    done
elif [[ "$target" == */* ]]; then
    # Support <pkg>/<series_prefix> when no <series_prefix>.sh exists (falls back to bud.sh)
    pkg_only="${target%%/*}"
    pb="buds/${pkg_only:0:1}/${pkg_only}"
    pb="${pb,,}"
    [[ -f "${pb}/bud.sh" ]] && bud_files+=("${pb}/bud.sh")
fi

if [[ "${#bud_files[@]}" -eq 0 ]]; then
    echo "No bud found for target: $target" >&2
    exit 1
fi

export UNY_ARCHIVE_FORMAT="${UNY_ARCHIVE_FORMAT:-zst}"
export UNY_FRUITS_REPO="${UNY_FRUITS_REPO:-unypkg/fruits}"

# Source pollinate.sh helpers (without requiring /uny chroot)
source "${tree_root}/tend/pollinate.sh"
uny_build_date

targets_json="["
first_target=1

for bud_path in "${bud_files[@]}"; do
    bud_abs="$(readlink -f "$bud_path")"
    work_src="$(mktemp -d)"

    (
        cd "$work_src"
        pkgname=""
        pkggit=""
        tag_filter=""
        gitdepth=""
        latest_ver=""
        latest_commit_id=""
        unset -f pkg_fetch pkg_prepare_source 2>/dev/null || true

        # Provide /uny/sources compatibility symlink if pkg_prepare_source cds to /uny/sources
        if [[ ! -e /uny/sources ]]; then
            sudo mkdir -p /uny 2>/dev/null || true
            sudo ln -sfn "$work_src" /uny/sources 2>/dev/null || true
        fi

        # shellcheck source=/dev/null
        source "$bud_abs"

        if declare -F pkg_fetch >/dev/null 2>&1; then
            pkg_fetch
        else
            uny_fetch_git
        fi

        # Compute next revision (-1, -2, ...)
        max_rev=0
        idx_file="${tree_root}/harvest/stored-fruits.idx"
        [[ -f "$idx_file" ]] || idx_file="${tree_root}/harvest/fresh-fruits.idx"
        if [[ -f "$idx_file" ]]; then
            while IFS= read -r rev; do
                [[ "$rev" =~ ^[0-9]+$ && "$rev" -gt "$max_rev" ]] && max_rev="$rev"
            done < <(awk -v p="$pkgname" -v v="${latest_ver}-" '
                $0 == "" { cur_p=""; next }
                /^P:/ { cur_p=substr($0, 3) }
                /^V:/ && cur_p == p {
                    ver = substr($0, 3)
                    if (index(ver, v) == 1) print substr(ver, length(v) + 1)
                }
            ' "$idx_file")
        fi
        if command -v gh >/dev/null 2>&1; then
            while IFS= read -r tag; do
                rev="${tag#"${pkgname}-${latest_ver}-"}"
                [[ "$rev" =~ ^[0-9]+$ && "$rev" -gt "$max_rev" ]] && max_rev="$rev"
            done < <(gh -R "$UNY_FRUITS_REPO" release list --limit 100 --json tagName -q '.[].tagName' 2>/dev/null | grep -E "^${pkgname}-${latest_ver}-[0-9]+$" || true)
        fi
        pkg_rev="$((max_rev + 1))"
        pkg_ver="${pkgname}-${latest_ver}-${pkg_rev}"

        dest="${out_abs}/${pkg_ver}"
        mkdir -p "$dest"
        shopt -s nullglob
        for item in "$work_src"/*.tar.* "$work_src"/vdet-*; do
            mv -f "$item" "$dest/"
        done
        cat >"${dest}/fetch-meta.env" <<EOF
latest_ver="${latest_ver}"
latest_commit_id="${latest_commit_id:-}"
UNY_PKG_REV="${pkg_rev}"
pkg_ver="${pkg_ver}"
EOF
        printf '%s\n' "$pkg_ver" >"${work_src}/.resolved_pkg_ver"
    )

    pkg_ver="$(cat "${work_src}/.resolved_pkg_ver")"
    rm -rf "$work_src"
    echo "Fetched ${bud_path} -> ${pkg_ver}"

    [[ "$first_target" -eq 0 ]] && targets_json+=","
    first_target=0
    targets_json+="{\"bud_path\":\"${bud_path}\",\"pkg_ver\":\"${pkg_ver}\"}"
done

targets_json+="]"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    printf 'targets=%s\n' "$targets_json" >>"$GITHUB_OUTPUT"
fi
echo "Targets matrix: $targets_json"
