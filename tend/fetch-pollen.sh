#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2034,SC2154
set -euo pipefail

# M4.6.5: Pollen-first source fetcher for unypkg/tree.
# 1. Verifies harvest/pollen.idx against harvest/pollen.idx.minisig using static rsign (when present).
# 2. Looks up (<pkg>, <pkg_ver>) in harvest/pollen.idx:
#    - Cache hit: downloads <pkg>-<pkg_ver>-pollen.tar.zst from unypkg/pollen Releases,
#      verifies exact sha256sum, never touches upstream.
#    - Cache miss:
#      * If UNY_POLLEN_STRICT=yes: fails immediately instructing to run pack-pollen first.
#      * If UNY_POLLEN_STRICT=no: falls back to local pack-pollen.sh --local.

target="${1:-}"
out_dir="${2:-_fetched}"
if [[ -z "$target" ]]; then
    echo "Usage: fetch-pollen.sh <bloom-target> [out-dir]" >&2
    exit 1
fi

tree_root="$(pwd)"
pollen_repo="${UNY_POLLEN_REPO:-unypkg/pollen}"
pollen_strict="${UNY_POLLEN_STRICT:-no}"
pollen_idx="${tree_root}/harvest/pollen.idx"
pollen_sig="${tree_root}/harvest/pollen.idx.minisig"
fruits_repo="${UNY_FRUITS_REPO:-unypkg/fruits}"

# Verify SLH-DSA signature on harvest/pollen.idx when both index and signature exist
verify_pollen_idx() {
    [[ -f "$pollen_idx" ]] || return 1
    if [[ -f "$pollen_sig" ]]; then
        local rsign_bin=""
        rsign_bin="$(command -v rsign || true)"
        if [[ -z "$rsign_bin" ]]; then
            for cand in /uny/pkg/rsign2/*/bin/rsign /uny/nux/bin/rsign; do
                [[ -x "$cand" ]] && rsign_bin="$cand" && break
            done
        fi
        local pubkey=""
        for cand in "${UNY_KEYS_DIR:-/uny/pkg/unypkg/keys}"/current.pub "${UNY_KEYS_DIR:-/uny/pkg/unypkg/keys}"/next.pub; do
            [[ -f "$cand" ]] && pubkey="$cand" && break
        done
        if [[ -n "$rsign_bin" && -n "$pubkey" ]]; then
            "$rsign_bin" verify "$pollen_idx" -p "$pubkey" -x "$pollen_sig" >/dev/null
            echo "Verified SLH-DSA signature on harvest/pollen.idx"
        fi
    fi
    return 0
}

# Resolve bloom target directory/directories
bucket="${target:0:1}"
bucket="${bucket,,}"
bloom_base="bloom/${bucket}/${target}"
[[ -d "$bloom_base" ]] || bloom_base="bloom/${target}"

declare -a pollen_files=()
if [[ -f "${bloom_base}/pollen.sh" ]]; then
    pollen_files+=("${bloom_base}/pollen.sh")
fi
if [[ -d "$bloom_base" ]]; then
    for sub in "${bloom_base}"/*/pollen.sh; do
        [[ -f "$sub" ]] && pollen_files+=("$sub")
    done
fi

if [[ "${#pollen_files[@]}" -eq 0 ]]; then
    echo "ERROR: No pollen.sh found for target '${target}' under bloom/." >&2
    exit 1
fi

out_abs="$(mkdir -p "$out_dir" && readlink -f "$out_dir")"
targets_json="["
first_target=1

has_idx=0
verify_pollen_idx && has_idx=1

for pfile in "${pollen_files[@]}"; do
    pdir="$(dirname "$pfile")"
    flower_path="${pdir}/flower.sh"
    [[ -f "$flower_path" ]] || {
        echo "ERROR: Missing ${flower_path}" >&2
        exit 1
    }

    # Read pkgname and optional pinned pkg_ver from pollen.sh (without executing pkg_fetch)
    pkgname=""
    pkg_ver_pin=""
    eval "$(bash -c '
        source "$1" >/dev/null 2>&1 || true
        printf "pkgname=%q\npkg_ver_pin=%q\n" "${pkgname:-}" "${pkg_ver:-}"
    ' _ "$pfile")"

    # Detect slotted package vs top-level package
    if [[ -f "$(dirname "$pdir")/pollen.sh" ]]; then
        slot_series="$(basename "$pdir")"
        exclude_slots=""
    else
        slot_series=""
        exclude_slots=""
        for slot_file in "${pdir}"/*/pollen.sh; do
            [[ -f "$slot_file" ]] || continue
            slot_name="$(basename "$(dirname "$slot_file")")"
            exclude_slots="${exclude_slots:+${exclude_slots} }${slot_name}"
        done
    fi

    # Derive sub_target for pack-pollen.sh --local
    sub_target="${pdir#bloom/}"
    if [[ "$sub_target" == ?/* ]]; then
        sub_target="${sub_target#*/}"
    fi

    # Look up K:V stanza in harvest/pollen.idx (POSIX awk)
    stanza_env=""
    if [[ "$has_idx" -eq 1 && -n "$pkgname" ]]; then
        best_ver="$(awk -v p="$pkgname" -v v="$pkg_ver_pin" -v s="$slot_series" -v x="$exclude_slots" '
            BEGIN { RS=""; FS="\n" }
            {
                cp=""; cv=""
                for (i = 1; i <= NF; i++) {
                    line = $i
                    if (substr(line, 1, 2) == "P:") cp = substr(line, 3)
                    else if (substr(line, 1, 2) == "V:") cv = substr(line, 3)
                }
                if (cp != p) next
                if (v != "") {
                    if (cv == v) print cv
                    next
                }
                if (s != "") {
                    if (cv == s || index(cv, s ".") == 1) print cv
                    next
                }
                excluded = 0
                n = split(x, toks, " ")
                for (i = 1; i <= n; i++) {
                    tok = toks[i]
                    if (tok == "") continue
                    if (cv == tok || index(cv, tok ".") == 1) {
                        excluded = 1
                        break
                    }
                }
                if (!excluded) print cv
            }
        ' "$pollen_idx" | sort -V | tail -n 1)"

        if [[ -n "$best_ver" ]]; then
            stanza_env="$(awk -v p="$pkgname" -v v="$best_ver" '
                BEGIN { RS=""; FS="\n" }
                {
                    cp=""; cv=""; cf=""; ch=""; cz=""; cc=""; ct=""; cu=""; cm=""
                    for (i = 1; i <= NF; i++) {
                        line = $i
                        if (substr(line, 1, 2) == "P:") cp = substr(line, 3)
                        else if (substr(line, 1, 2) == "V:") cv = substr(line, 3)
                        else if (substr(line, 1, 2) == "F:") cf = substr(line, 3)
                        else if (substr(line, 1, 2) == "H:") ch = substr(line, 3)
                        else if (substr(line, 1, 2) == "Z:") cz = substr(line, 3)
                        else if (substr(line, 1, 2) == "C:") cc = substr(line, 3)
                        else if (substr(line, 1, 2) == "t:") ct = substr(line, 3)
                        else if (substr(line, 1, 2) == "U:") cu = substr(line, 3)
                        else if (substr(line, 1, 2) == "M:") cm = substr(line, 3)
                    }
                    if (cp == p && cv == v) {
                        out_v = cv; out_f = cf; out_h = ch; out_c = cc
                        out_u = cu; out_m = cm; found = 1
                    }
                }
                END {
                    if (found) {
                        printf "latest_ver=%s\nfilename=%s\nexpected_sha=%s\nlatest_commit_id=%s\nupstream_url=%s\nmirror_url=%s\n",
                            out_v, out_f, out_h, out_c, out_u, out_m
                    }
                }
            ' "$pollen_idx")"
        fi
    fi

    pollen_tar=""
    latest_ver=""
    latest_commit_id=""
    filename=""
    expected_sha=""
    upstream_url=""
    mirror_url=""

    if [[ -n "$stanza_env" ]]; then
        # Cache HIT: download from unypkg/pollen Releases & verify exact sha256
        while IFS='=' read -r k val; do
            case "$k" in
            latest_ver) latest_ver="$val" ;;
            filename) filename="$val" ;;
            expected_sha) expected_sha="$val" ;;
            latest_commit_id) latest_commit_id="$val" ;;
            upstream_url) upstream_url="$val" ;;
            mirror_url) mirror_url="$val" ;;
            esac
        done <<<"$stanza_env"
        dl_url="https://github.com/${pollen_repo}/releases/download/${pkgname}/${filename}"
        pollen_tar="${out_abs}/${filename}"
        echo "Pollen HIT for ${pkgname}/${latest_ver}: downloading ${dl_url} (provenance: ${upstream_url}${mirror_url:+ via ${mirror_url}})"
        curl -fsSL --retry 4 --retry-delay 3 --retry-all-errors -o "$pollen_tar" "$dl_url"
        actual_sha="$(sha256sum "$pollen_tar" | awk '{print $1}')"
        if [[ "$actual_sha" != "$expected_sha" ]]; then
            echo "ERROR: SHA256 mismatch for ${filename}! expected=${expected_sha} actual=${actual_sha}" >&2
            rm -f "$pollen_tar"
            exit 1
        fi
        echo "Verified sha256 for ${filename}: ${actual_sha}"
    else
        # Cache MISS
        if [[ "$pollen_strict" == "yes" ]]; then
            echo "ERROR: Pollen cache miss for '${pkgname}' (ver=${pkg_ver_pin:-${slot_series:-latest}}) with UNY_POLLEN_STRICT=yes." >&2
            echo "Run pack-pollen.yml (or tend/pack-pollen.sh ${sub_target}) first." >&2
            exit 1
        fi
        echo "Pollen MISS for '${pkgname}' (UNY_POLLEN_STRICT=no): running pack-pollen.sh --local"
        tmp_pollen_out="$(mktemp -d)"
        "${tree_root}/tend/pack-pollen.sh" "$sub_target" "$tmp_pollen_out" --local
        stanza_file="$(find "$tmp_pollen_out" -maxdepth 1 -name '*-pollen.idx' | head -n 1)"
        while IFS= read -r line; do
            case "$line" in
            V:*) latest_ver="${line#V:}" ;;
            F:*) filename="${line#F:}" ;;
            C:*) latest_commit_id="${line#C:}" ;;
            esac
        done <"$stanza_file"
        mv -f "${tmp_pollen_out}/${filename}" "${out_abs}/${filename}"
        pollen_tar="${out_abs}/${filename}"
        rm -rf "$tmp_pollen_out"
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
        done < <(gh -R "$fruits_repo" release list --limit 100 --json tagName -q '.[].tagName' 2>/dev/null | grep -E "^${pkgname}-${latest_ver}-[0-9]+$" || true)
    fi
    pkg_rev="$((max_rev + 1))"
    full_pkg_ver="${pkgname}-${latest_ver}-${pkg_rev}"

    dest="${out_abs}/${full_pkg_ver}"
    mkdir -p "$dest"
    mv -f "$pollen_tar" "${dest}/${filename}"
    cat >"${dest}/fetch-meta.env" <<EOF
latest_ver="${latest_ver}"
latest_commit_id="${latest_commit_id:-}"
UNY_PKG_REV="${pkg_rev}"
pkg_ver="${full_pkg_ver}"
UNY_POLLEN_TARBALL="${filename}"
EOF

    [[ "$first_target" -eq 0 ]] && targets_json+=","
    first_target=0
    targets_json+="{\"flower_path\":\"${flower_path}\",\"pkg_ver\":\"${full_pkg_ver}\"}"
done

targets_json+="]"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    printf 'targets=%s\n' "$targets_json" >>"$GITHUB_OUTPUT"
fi
echo "Targets matrix: $targets_json"
