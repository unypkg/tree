#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2034,SC2154
set -euo pipefail

# M4.6.3: Deterministic, completely vendored Pollen packer for unypkg/pollen.
# Usage: pack-pollen.sh <target> [out-dir] [--local] [--force]
#   <target>: e.g. bash, m4, openssl, openssl/3.5, php/7.4
#   Produces: <out-dir>/<pkg>-<upstream_ver>-pollen.tar.zst
#             <out-dir>/<pkg>-<upstream_ver>-pollen.idx (APKINDEX-style K:V stanza for harvest/pollen.idx)

target=""
out_dir="_pollen"
local_mode="no"
force_pack="no"

for arg in "$@"; do
    case "$arg" in
        --local) local_mode="yes" ;;
        --force) force_pack="yes" ;;
        -*)
            echo "Unknown option: $arg" >&2
            exit 2
            ;;
        *)
            if [[ -z "$target" ]]; then
                target="$arg"
            else
                out_dir="$arg"
            fi
            ;;
    esac
done

if [[ -z "$target" ]]; then
    echo "Usage: pack-pollen.sh <target> [out-dir] [--local] [--force]" >&2
    exit 1
fi

tree_root="$(pwd)"

# Retry helper for transient upstream hiccups
uny_fetch_retry() {
    local attempts="${UNY_FETCH_RETRIES:-4}"
    local delay="${UNY_FETCH_RETRY_DELAY:-3}"
    local n=1 rc=0
    while true; do
        if "$@"; then return 0; else rc=$?; fi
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

# Re-exec inside unyc when UNY_POLLEN_IN_CHROOT=yes (default)
if [[ "${UNY_POLLEN_IN_CHROOT:-yes}" == "yes" ]]; then
    if [[ $EUID -gt 0 ]]; then
        echo "ERROR: UNY_POLLEN_IN_CHROOT=yes requires root." >&2
        exit 1
    fi
    if [[ ! -d /uny/pkg/glibc ]]; then
        mkdir -p /uny
        base_tag="$(gh release list -R unypkg/root --limit 50 --json tagName,isPrerelease -q '[.[] | select((.isPrerelease | not) and (.tagName | startswith("trunk-") or startswith("sapling-")))][0].tagName')"
        if [[ -z "$base_tag" || "$base_tag" == "null" ]]; then
            echo "ERROR: No trunk/sapling release found to bootstrap /uny for pollen packing." >&2
            exit 1
        fi
        echo "Bootstrapping /uny from unypkg/root ($base_tag) for hermetic pollen packing..."
        rm -rf /tmp/uny-pollen-dl && mkdir -p /tmp/uny-pollen-dl
        uny_fetch_retry gh release download "$base_tag" -R unypkg/root -p "unypkg-*.tar.*" -D /tmp/uny-pollen-dl
        base_archive="$(find /tmp/uny-pollen-dl -maxdepth 1 -type f ! -name '*-logs-*' | head -n 1)"
        tar --auto-compress -xf "$base_archive" -C /uny
        rm -rf /tmp/uny-pollen-dl
    fi

    mkdir -p /uny/pkg/unypkg /uny/build/tree-pollen /uny/tmp /uny/etc/ssl/certs
    chmod 1777 /uny/tmp
    cp -L /etc/resolv.conf /uny/etc/resolv.conf 2>/dev/null || true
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

    rm -rf /uny/build/tree-pollen /uny/build/pollen-out
    mkdir -p /uny/build/tree-pollen
    cp -a "${tree_root}/tend" "${tree_root}/bloom" "${tree_root}/harvest" /uny/build/tree-pollen/

    extra_flags=""
    [[ "$local_mode" == "yes" ]] && extra_flags+=" --local"
    [[ "$force_pack" == "yes" ]] && extra_flags+=" --force"

    {
        printf 'set -euo pipefail\n'
        printf 'export PATH="/uny/pkg/unypkg/bin:/uny/nux/bin:/nux/bin:/usr/bin:/bin:/usr/sbin:/sbin"\n'
        printf '[ -d /uny/nux/lib ] && export LD_LIBRARY_PATH="/uny/nux/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"\n'
        printf 'ca_bundle=/etc/ssl/certs/ca-certificates.crt\n'
        printf 'if [ -s /uny/etc/ssl/certs/ca-certificates.crt ]; then ca_bundle=/uny/etc/ssl/certs/ca-certificates.crt; else _c=$(find /uny/pkg/ca-certificates -maxdepth 5 -type f -name ca-certificates.crt 2>/dev/null | sort -V | tail -n 1 || true); if [ -n "$_c" ]; then ca_bundle="$_c"; fi; fi\n'
        printf 'export SSL_CERT_FILE="$ca_bundle"\n'
        printf 'export CURL_CA_BUNDLE="$ca_bundle"\n'
        printf 'export GIT_SSL_CAINFO="$ca_bundle"\n'
        printf 'export UNY_POLLEN_IN_CHROOT=no\n'
        printf 'export UNY_POLLEN_REPO=%q\n' "${UNY_POLLEN_REPO:-unypkg/pollen}"
        printf 'cd /build/tree-pollen\n'
        printf './tend/pack-pollen.sh %q /build/pollen-out%s\n' "$target" "$extra_flags"
    } | unyc

    mkdir -p "$out_dir"
    out_abs="$(readlink -f "$out_dir")"
    cp -a /uny/build/pollen-out/. "$out_abs/"
    exit 0
fi

# Inside chroot (or UNY_POLLEN_IN_CHROOT=no)
out_abs="$(mkdir -p "$out_dir" && readlink -f "$out_dir")"

bucket="${target:0:1}"
bucket="${bucket,,}"
pollen_file=""
if [[ -f "bloom/${bucket}/${target}/pollen.sh" ]]; then
    pollen_file="bloom/${bucket}/${target}/pollen.sh"
elif [[ -f "bloom/${target}/pollen.sh" ]]; then
    pollen_file="bloom/${target}/pollen.sh"
else
    echo "ERROR: No pollen.sh found for target '${target}' under bloom/." >&2
    exit 1
fi
pollen_abs="$(readlink -f "$pollen_file")"

# Source pollinate.sh helpers (without requiring /uny chroot)
export UNY_ARCHIVE_FORMAT="zst"
source "${tree_root}/tend/pollinate.sh"
uny_build_date

# Wrap curl so pkg_fetch() gets bounded retries
curl() {
    local arg has_retry=0
    for arg in "$@"; do
        case "$arg" in --retry | --retry=*) has_retry=1 ;; esac
    done
    if [[ "$has_retry" -eq 0 ]]; then
        command curl --retry 4 --retry-delay 3 --retry-all-errors --connect-timeout 15 "$@"
    else
        command curl "$@"
    fi
}

# Shim wget -> curl inside minimal unyc environments that do not ship wget
wget() {
    if command -v /usr/bin/wget >/dev/null 2>&1; then
        command wget --tries=4 --waitretry=3 --retry-connrefused --timeout=20 "$@"
        return
    fi
    local out="" url=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -q | --quiet | -nv | --no-verbose | -c | --continue) shift ;;
            -O-)
                out="-"
                shift
                ;;
            -O)
                out="${2:-}"
                shift 2
                ;;
            -O*)
                out="${1#-O}"
                shift
                ;;
            --output-document=*)
                out="${1#*=}"
                shift
                ;;
            -T | --timeout | -t | --tries | --waitretry) shift 2 ;;
            -*) shift ;;
            *)
                url="$1"
                shift
                ;;
        esac
    done
    [[ -n "$url" ]] || {
        echo "wget shim: missing URL" >&2
        return 1
    }
    if [[ "$out" == "-" ]]; then
        curl -fsSL "$url"
    elif [[ -n "$out" ]]; then
        curl -fsSL -o "$out" "$url"
    else
        curl -fsSLO "$url"
    fi
}

work_src="$(mktemp -d)"
trap 'rm -rf "$work_src"' EXIT

(
    cd "$work_src"
    pkgname=""
    pkggit=""
    tag_filter=""
    gitdepth=""
    latest_ver=""
    latest_commit_id=""
    UNY_POLLEN_KEEP_GIT="no"
    uny_mirror_repo=""
    uny_mirror_upstream=""
    declare -a uny_fetch_deps=()
    unset -f pkg_fetch pkg_prepare_source 2>/dev/null || true

    # Compatibility symlink if pkg_fetch() cds to /uny/sources
    if [[ ! -e /uny/sources ]]; then
        mkdir -p /uny 2>/dev/null || true
        ln -sfn "$work_src" /uny/sources 2>/dev/null || true
    fi

    # shellcheck source=/dev/null
    source "$pollen_abs"

    # Install any pollen fetch/vendor deps inside unyc (e.g. rust, go, perl)
    _unyp_bin="$(command -v unyp || true)"
    [[ -z "$_unyp_bin" && -x /uny/pkg/unypkg/bin/unyp ]] && _unyp_bin="/uny/pkg/unypkg/bin/unyp"
    if [[ "${#uny_fetch_deps[@]}" -gt 0 && -n "$_unyp_bin" ]]; then
        echo "Ensuring fetch deps inside unyc: ${uny_fetch_deps[*]}"
        "$_unyp_bin" u || true
        "$_unyp_bin" install "${uny_fetch_deps[@]}"
        for fdep in "${uny_fetch_deps[@]}"; do
            fdep_pkg="${fdep%%[:/]*}"
            if declare -F uny_latest_pkg_dir >/dev/null 2>&1; then
                fdep_dir="$(uny_latest_pkg_dir "$fdep_pkg" 2>/dev/null || true)"
            else
                fdep_dir="$(find "/uny/pkg/${fdep_pkg}" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -n 1 || true)"
            fi
            [[ -n "$fdep_dir" ]] || continue
            if [[ -d "${fdep_dir}/bin" && ":${PATH}:" != *":${fdep_dir}/bin:"* ]]; then
                export PATH="${fdep_dir}/bin:${PATH}"
            fi
        done
    fi

    # M4.6.4: When uny_mirror_repo is set, rewrite Savannah/upstream URL to unysrc mirror for cloning
    # Always preserve authoritative canonical upstream URL in upstream_url (U:).
    used_mirror_url=""
    upstream_url="${uny_mirror_upstream:-}"
    if [[ -z "$upstream_url" && -n "${pkggit:-}" ]]; then
        upstream_url="$(printf '%s' "$pkggit" | awk '{print $1}')"
    fi
    if [[ -n "$uny_mirror_repo" ]]; then
        mirror_url="https://github.com/unysrc/${uny_mirror_repo}.git"
        if [[ -n "${pkggit:-}" ]]; then
            refspec="$(printf '%s' "$pkggit" | awk '{$1=""; sub(/^[[:space:]]+/, ""); print}')"
            if GIT_TERMINAL_PROMPT=0 git ls-remote --exit-code "$mirror_url" HEAD >/dev/null 2>&1; then
                pkggit="${mirror_url}${refspec:+ ${refspec}}"
                used_mirror_url="$mirror_url"
                echo "Using unysrc mirror for ${pkgname}: ${mirror_url} (provenance: ${upstream_url})"
            else
                echo "WARNING: unysrc mirror ${mirror_url} not reachable yet; falling back to upstream ${upstream_url}" >&2
            fi
        fi
    fi

    if declare -F pkg_fetch >/dev/null 2>&1; then
        uny_fetch_retry pkg_fetch
    else
        uny_fetch_retry uny_fetch_git
    fi

    if [[ -z "${latest_ver:-}" ]]; then
        echo "ERROR: Could not determine upstream version for ${pollen_file}" >&2
        exit 1
    fi

    stage_root="${work_src}/.pollen-stage"
    stage_dir="${stage_root}/${pkgname}-${latest_ver}"
    mkdir -p "$stage_dir"

    # Extract any archive produced by pkg_fetch/uny_fetch_git into clean stage_dir
    shopt -s nullglob
    archives=("$work_src"/*.tar.*)
    if [[ "${#archives[@]}" -gt 0 ]]; then
        tar --auto-compress -xf "${archives[0]}" -C "$stage_dir" --strip-components=1
    elif [[ -d "${work_src}/${pkg_git_repo_dir:-$pkgname}" ]]; then
        cp -a "${work_src}/${pkg_git_repo_dir:-$pkgname}/." "$stage_dir/"
    else
        echo "ERROR: No fetched source directory or archive found for ${pkgname}-${latest_ver}" >&2
        exit 1
    fi

    # Record git commit and SOURCE_DATE_EPOCH before stripping .git
    git_commit="${latest_commit_id:--}"
    source_date_epoch="${UNY_SOURCE_DATE_EPOCH:-0}"
    if [[ -d "${stage_dir}/.git" ]]; then
        if [[ -z "$git_commit" || "$git_commit" == "-" ]]; then
            git_commit="$(git -C "$stage_dir" rev-parse HEAD 2>/dev/null || echo "-")"
        fi
        if [[ "$source_date_epoch" == "0" || -z "$source_date_epoch" ]]; then
            source_date_epoch="$(git -C "$stage_dir" log -1 --format=%ct 2>/dev/null || echo "0")"
        fi
    fi
    if [[ "$source_date_epoch" == "0" || -z "$source_date_epoch" ]]; then
        source_date_epoch="$(find "$stage_dir" -mindepth 1 -printf '%T@\n' 2>/dev/null | sort -n | tail -n 1 | cut -d. -f1)"
        [[ "$source_date_epoch" =~ ^[0-9]+$ ]] || source_date_epoch="0"
    fi

    # Enforce complete offline vendoring for Go/Rust ecosystems
    if [[ " ${uny_fetch_deps[*]:-} " == *" rust "* ]]; then
        if [[ ! -d "${stage_dir}/vendor" || ! -s "${stage_dir}/.cargo/config.toml" ]]; then
            echo "ERROR: Rust pollen for ${pkgname}-${latest_ver} is missing vendor/ or .cargo/config.toml!" >&2
            exit 1
        fi
    fi
    if [[ " ${uny_fetch_deps[*]:-} " == *" go "* ]]; then
        if [[ ! -d "${stage_dir}/vendor" || ! -s "${stage_dir}/vendor/modules.txt" ]]; then
            echo "ERROR: Go pollen for ${pkgname}-${latest_ver} is missing vendor/ or vendor/modules.txt!" >&2
            exit 1
        fi
    fi

    # Strip .git (including nested submodule .git dirs/files) unless UNY_POLLEN_KEEP_GIT=yes (e.g. crowdsec)
    if [[ "${UNY_POLLEN_KEEP_GIT}" != "yes" ]]; then
        find "$stage_dir" -name .git -prune -exec rm -rf {} +
    fi

    # Deterministic tarball: <pkg>-<upstream_ver>-pollen.tar.zst
    filename="${pkgname}-${latest_ver}-pollen.tar.zst"
    out_tarball="${out_abs}/${filename}"
    rm -f "$out_tarball"

    LC_ALL=C TZ=UTC tar \
        --sort=name \
        --format=posix \
        --mtime="@${source_date_epoch}" \
        --owner=0 --group=0 --numeric-owner \
        --pax-option='exthdr.name=%d/PaxHeaders/%f,delete=atime,delete=ctime' \
        -cf - -C "$stage_root" "${pkgname}-${latest_ver}" |
        zstd -T1 "-${UNY_POLLEN_ZSTD_LEVEL:-6}" -o "$out_tarball"

    sha256="$(sha256sum "$out_tarball" | awk '{print $1}')"
    size_bytes="$(wc -c <"$out_tarball" | tr -d ' ')"

    if [[ "$size_bytes" -lt 512 ]]; then
        echo "ERROR: Packed pollen tarball ${filename} is suspiciously tiny (${size_bytes} bytes) — refusing to publish!" >&2
        exit 1
    fi

    # Emit APKINDEX-style K:V stanza for harvest/pollen.idx
    # Include M: only when actually fetched via a mirror.
    {
        printf 'P:%s\n' "$pkgname"
        printf 'V:%s\n' "$latest_ver"
        printf 'F:%s\n' "$filename"
        printf 'H:%s\n' "$sha256"
        printf 'Z:%s\n' "$size_bytes"
        printf 'C:%s\n' "${git_commit:--}"
        printf 't:%s\n' "$source_date_epoch"
        printf 'U:%s\n' "${upstream_url:--}"
        if [[ -n "${used_mirror_url:-}" ]]; then
            printf 'M:%s\n' "$used_mirror_url"
        fi
    } >"${out_abs}/${pkgname}-${latest_ver}-pollen.idx"

    echo "Packed pollen: ${out_tarball}"
    echo "  sha256=${sha256} size_bytes=${size_bytes} commit=${git_commit} epoch=${source_date_epoch}${used_mirror_url:+ mirror=${used_mirror_url}}"
)
