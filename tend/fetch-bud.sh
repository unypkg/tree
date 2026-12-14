#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2034,SC2154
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

# Bounded retry/backoff helper for transient upstream mirror/network hiccups.
uny_fetch_retry() {
    local attempts="${UNY_FETCH_RETRIES:-4}"
    local delay="${UNY_FETCH_RETRY_DELAY:-3}"
    local n=1
    local rc=0
    while true; do
        if "$@"; then
            return 0
        else
            rc=$?
        fi
        if [[ "$n" -ge "$attempts" ]]; then
            echo "ERROR: Command failed after ${attempts} attempts (exit ${rc}): $*" >&2
            return "$rc"
        fi
        echo "WARNING: Attempt ${n}/${attempts} failed (exit ${rc}); retrying in ${delay}s: $*" >&2
        sleep "$delay"
        n=$((n + 1))
        delay=$((delay * 2))
    done
}

# Wrap curl and wget so bud pkg_fetch() hooks inherit bounded retry/backoff.
curl() {
    local arg has_retry=0
    for arg in "$@"; do
        case "$arg" in
        --retry | --retry=*) has_retry=1 ;;
        esac
    done
    if [[ "$has_retry" -eq 0 ]]; then
        command curl --retry 4 --retry-delay 3 --retry-all-errors --connect-timeout 15 "$@"
    else
        command curl "$@"
    fi
}

wget() {
    local arg has_tries=0
    for arg in "$@"; do
        case "$arg" in
        --tries | --tries=* | -t | -t*) has_tries=1 ;;
        esac
    done
    if [[ "$has_tries" -eq 0 ]]; then
        command wget --tries=4 --waitretry=3 --retry-connrefused --timeout=20 "$@"
    else
        command wget "$@"
    fi
}

if [[ "${UNY_FETCH_IN_CHROOT:-yes}" == "yes" ]]; then
    if [[ $EUID -gt 0 ]]; then
        echo "ERROR: UNY_FETCH_IN_CHROOT=yes requires root." >&2
        exit 1
    fi
    if [[ ! -d /uny/pkg/glibc ]]; then
        mkdir -p /uny
        if [[ "${UNY_TEST_MODE:-no}" == "yes" ]]; then
            base_tag="$(gh release list -R "${UNY_TEST_REPO:-unypkg/root}" --limit 50 --json tagName -q '[.[] | select(.tagName | startswith("trunk-test-") or startswith("sapling-test-") or startswith("base-test-"))][0].tagName')"
        else
            base_tag="$(gh release list -R unypkg/root --limit 50 --json tagName,isPrerelease -q '[.[] | select((.isPrerelease | not) and (.tagName | startswith("trunk-") or startswith("sapling-")))][0].tagName')"
        fi
        if [[ -z "$base_tag" || "$base_tag" == "null" ]]; then
            echo "ERROR: No trunk/sapling release found to bootstrap /uny for fetch." >&2
            exit 1
        fi
        echo "Bootstrapping /uny from ${UNY_TEST_REPO:-unypkg/root} ($base_tag) for hermetic fetch..."
        rm -rf /tmp/uny-fetch-dl
        mkdir -p /tmp/uny-fetch-dl
        uny_fetch_retry gh release download "$base_tag" -R "${UNY_TEST_REPO:-unypkg/root}" -p "unypkg-*.tar.*" -D /tmp/uny-fetch-dl
        base_archive="$(find /tmp/uny-fetch-dl -maxdepth 1 -type f ! -name '*-logs-*' | head -n 1)"
        tar --auto-compress -xf "$base_archive" -C /uny
        rm -rf /tmp/uny-fetch-dl
    fi

    mkdir -p /uny/pkg/unypkg /uny/build/tree-fetch /uny/tmp /uny/etc/ssl/certs
    chmod 1777 /uny/tmp
    cp -L /etc/resolv.conf /uny/etc/resolv.conf 2>/dev/null || true
    # Prefer unypkg-managed CA bundle if present; fall back to host bundle during bootstrap.
    if [[ ! -s /uny/etc/ssl/certs/ca-certificates.crt ]]; then
        uny_ca="$(find /uny/pkg/ca-certificates -type f \( -name 'ca-certificates.crt' -o -name 'ca-bundle.crt' \) 2>/dev/null | sort -V | tail -n 1 || true)"
        if [[ -n "$uny_ca" ]]; then
            cp -L "$uny_ca" /uny/etc/ssl/certs/ca-certificates.crt
        elif [[ -s /etc/ssl/certs/ca-certificates.crt ]]; then
            cp -L /etc/ssl/certs/ca-certificates.crt /uny/etc/ssl/certs/ca-certificates.crt
        fi
    fi
    if [[ -n "${UNY_UNYPKG_DIR:-}" && -d "$UNY_UNYPKG_DIR" ]]; then
        rm -rf /uny/pkg/unypkg/bin /uny/pkg/unypkg/lib /uny/pkg/unypkg/inst /uny/pkg/unypkg/keys
        cp -a "$UNY_UNYPKG_DIR"/* /uny/pkg/unypkg/
    fi
    chmod +x /uny/pkg/unypkg/bin/unyp /uny/pkg/unypkg/bin/unyc
    ln -sf /uny/pkg/unypkg/bin/unyp /bin/unyp
    ln -sf /uny/pkg/unypkg/bin/unyc /bin/unyc

    rm -rf /uny/build/tree-fetch /uny/build/fetched-out /uny/build/fetched-targets.json
    mkdir -p /uny/build/tree-fetch
    cp -a "${tree_root}/tend" "${tree_root}/buds" "${tree_root}/harvest" /uny/build/tree-fetch/

    {
        printf 'set -euo pipefail\n'
        printf 'export PATH="/uny/nux/bin:/nux/bin:/usr/bin:/bin:/usr/sbin:/sbin"\n'
        printf 'ca_bundle=/etc/ssl/certs/ca-certificates.crt\n'
        printf 'for _c in /uny/pkg/ca-certificates/*/etc/ssl/certs/ca-certificates.crt /pkg/ca-certificates/*/etc/ssl/certs/ca-certificates.crt; do [ -s "$_c" ] && ca_bundle="$_c"; done\n'
        printf 'export SSL_CERT_FILE="$ca_bundle"\n'
        printf 'export CURL_CA_BUNDLE="$ca_bundle"\n'
        printf 'export GIT_SSL_CAINFO="$ca_bundle"\n'
        printf 'export M4=/uny/nux/bin/m4\n'
        printf '[ -x "$M4" ] || M4="$(command -v m4 || true)"\n'
        printf 'export UNY_FETCH_IN_CHROOT=no\n'
        printf 'export UNY_ARCHIVE_FORMAT=%q\n' "${UNY_ARCHIVE_FORMAT:-zst}"
        printf 'export UNY_FRUITS_REPO=%q\n' "${UNY_FRUITS_REPO:-unypkg/fruits}"
        printf 'export UNY_TARGETS_FILE=/build/fetched-targets.json\n'
        printf 'cd /build/tree-fetch\n'
        printf './tend/fetch-bud.sh %q /build/fetched-out\n' "$target"
    } | unyc

    mkdir -p "$out_dir"
    out_abs="$(readlink -f "$out_dir")"
    cp -a /uny/build/fetched-out/. "$out_abs/"
    if [[ -n "${GITHUB_OUTPUT:-}" && -s /uny/build/fetched-targets.json ]]; then
        printf 'targets=%s\n' "$(cat /uny/build/fetched-targets.json)" >>"$GITHUB_OUTPUT"
    fi
    exit 0
fi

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
        declare -a uny_fetch_deps=()
        unset -f pkg_fetch pkg_prepare_source 2>/dev/null || true

        # Provide /uny/sources compatibility symlink if pkg_prepare_source/pkg_fetch cds to /uny/sources
        if [[ ! -e /uny/sources ]]; then
            if [[ $EUID -eq 0 ]]; then
                mkdir -p /uny 2>/dev/null || true
                ln -sfn "$work_src" /uny/sources 2>/dev/null || true
            else
                sudo mkdir -p /uny 2>/dev/null || true
                sudo ln -sfn "$work_src" /uny/sources 2>/dev/null || true
            fi
        fi

        # shellcheck source=/dev/null
        source "$bud_abs"

        # Ensure any bud-specific fetch tools (uny_fetch_deps) are installed inside unyc.
        if [[ "${#uny_fetch_deps[@]}" -gt 0 ]] && command -v unyp >/dev/null 2>&1; then
            declare -a missing_fetch_deps=()
            for fdep in "${uny_fetch_deps[@]}"; do
                fdep_pkg="${fdep%%[:/]*}"
                if [[ -n "$fdep_pkg" ]] && ! compgen -G "/uny/pkg/${fdep_pkg}/*" >/dev/null && ! compgen -G "/pkg/${fdep_pkg}/*" >/dev/null; then
                    missing_fetch_deps+=("$fdep")
                fi
            done
            if [[ "${#missing_fetch_deps[@]}" -gt 0 ]]; then
                echo "Installing fetch deps inside unyc: ${missing_fetch_deps[*]}"
                unyp install "${missing_fetch_deps[@]}"
            fi
            for fdep in "${uny_fetch_deps[@]}"; do
                fdep_pkg="${fdep%%[:/]*}"
                for fbin in /uny/pkg/"${fdep_pkg}"/*/bin /pkg/"${fdep_pkg}"/*/bin; do
                    if [[ -d "$fbin" && ":${PATH}:" != *":${fbin}:"* ]]; then
                        export PATH="${fbin}:${PATH}"
                    fi
                done
            done
        fi

        if declare -F pkg_fetch >/dev/null 2>&1; then
            uny_fetch_retry pkg_fetch || {
                echo "ERROR: Failed to fetch sources for ${bud_path} (pkg_fetch)." >&2
                exit 1
            }
        else
            uny_fetch_retry uny_fetch_git || {
                echo "ERROR: Failed to fetch sources for ${bud_path} (uny_fetch_git)." >&2
                exit 1
            }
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
if [[ -n "${UNY_TARGETS_FILE:-}" ]]; then
    printf '%s\n' "$targets_json" >"$UNY_TARGETS_FILE"
fi
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    printf 'targets=%s\n' "$targets_json" >>"$GITHUB_OUTPUT"
fi
echo "Targets matrix: $targets_json"
