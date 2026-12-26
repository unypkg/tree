#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2154
set -euo pipefail

# Build a flower under bloom/<x>/<pkg>/flower.sh offline against its verified pollen tarball,
# verify ELFs, split runtime/-dev/-doc/-src fruits, and optionally publish to unypkg/fruits.
# Flower file defines: pkgname, uny_bdeps=(...), optional uny_rdeps/uny_lib_splits, and pkg_build()

if [[ $EUID -gt 0 ]]; then
    echo "Not root, exiting..." >&2
    exit 1
fi

bud_file="${1:-}"
if [[ -z "$bud_file" || ! -f "$bud_file" ]]; then
    echo "Usage: grow-fruit.sh <flower.sh>" >&2
    exit 1
fi
bud_abs="$(readlink -f "$bud_file")"
tree_root="$(pwd)"

export UNY_TEST_MODE="${UNY_TEST_MODE:-yes}"
export UNY_TEST_REPO="${UNY_TEST_REPO:-unypkg/root}"
export UNY_ARCHIVE_FORMAT="${UNY_ARCHIVE_FORMAT:-zst}"
export UNY_UNYPKG_REF="${UNY_UNYPKG_REF:-test}"

if [[ -f UNY_AUTO_PAT ]]; then
    UNY_AUTO_PAT="$(cat UNY_AUTO_PAT)"
    export UNY_AUTO_PAT
fi
if [[ -f GH_TOKEN ]]; then
    GH_TOKEN="$(cat GH_TOKEN)"
    export GH_TOKEN
fi

# Bootstrap /uny base rootfs on fresh runner if not already present
if [[ ! -d /uny/pkg/glibc ]]; then
    mkdir -p /uny
    if [[ "$UNY_TEST_MODE" == "yes" ]]; then
        base_tag="$(gh api "repos/${UNY_TEST_REPO}/releases?per_page=30" --jq '[.[] | select((.draft | not) and (.tag_name | startswith("trunk-test-") or startswith("sapling-test-") or startswith("base-test-")) and any(.assets[]; .state == "uploaded" and (.name | test("^unypkg-.*\\.tar\\."))))][0].tag_name // empty')"
        if [[ -z "$base_tag" || "$base_tag" == "null" ]]; then
            echo "ERROR: No completed trunk-test-*, sapling-test-*, or base-test-* release with uploaded archive found in $UNY_TEST_REPO." >&2
            exit 1
        fi
        echo "Bootstrapping /uny from $UNY_TEST_REPO ($base_tag)..."
        for _dl_try in 1 2 3 4; do
            rm -rf /tmp/uny-base-dl && mkdir -p /tmp/uny-base-dl
            if gh release download "$base_tag" -R "$UNY_TEST_REPO" -p "unypkg-*.tar.*" -D /tmp/uny-base-dl; then
                break
            fi
            [[ "$_dl_try" -eq 4 ]] && exit 1
            echo "WARNING: bootstrap download attempt ${_dl_try}/4 failed; retrying in $((_dl_try * 3))s..." >&2
            sleep "$((_dl_try * 3))"
        done
        base_archive="$(find /tmp/uny-base-dl -maxdepth 1 -type f ! -name '*-logs-*' | head -n 1)"
        tar --auto-compress -xf "$base_archive" -C /uny
        rm -rf /tmp/uny-base-dl
    else
        base_tag="$(gh api "repos/unypkg/root/releases?per_page=30" --jq '[.[] | select((.draft | not) and (.prerelease | not) and (.tag_name | startswith("trunk-") or startswith("sapling-")) and any(.assets[]; .state == "uploaded" and (.name | test("^unypkg-.*\\.tar\\."))))][0].tag_name // empty')"
        if [[ -z "$base_tag" || "$base_tag" == "null" ]]; then
            echo "ERROR: No completed trunk-* or sapling-* release with uploaded archive found in unypkg/root." >&2
            exit 1
        fi
        echo "Bootstrapping /uny from unypkg/root ($base_tag)..."
        for _dl_try in 1 2 3 4; do
            rm -rf /tmp/uny-base-dl && mkdir -p /tmp/uny-base-dl
            if gh release download "$base_tag" -R unypkg/root -p "unypkg-*.tar.*" -D /tmp/uny-base-dl; then
                break
            fi
            [[ "$_dl_try" -eq 4 ]] && exit 1
            echo "WARNING: bootstrap download attempt ${_dl_try}/4 failed; retrying in $((_dl_try * 3))s..." >&2
            sleep "$((_dl_try * 3))"
        done
        base_archive="$(find /tmp/uny-base-dl -maxdepth 1 -type f ! -name '*-logs-*' | head -n 1)"
        tar --auto-compress -xf "$base_archive" -C /uny
        rm -rf /tmp/uny-base-dl
    fi
fi

# Optionally refresh /uny/pkg/unypkg from a checked-out unypkg directory
mkdir -p /uny/pkg/unypkg /uny/git/unypkg/lib /uny/git/tree/tend /uny/build /uny/tmp /uny/etc/ssl/certs
chmod 1777 /uny/tmp
if [[ -f /etc/ssl/certs/ca-certificates.crt && ! -f /uny/etc/ssl/certs/ca-certificates.crt ]]; then
    cp -L /etc/ssl/certs/ca-certificates.crt /uny/etc/ssl/certs/ca-certificates.crt
fi
if [[ -n "${UNY_UNYPKG_DIR:-}" && -d "$UNY_UNYPKG_DIR" ]]; then
    # trunk-* may have /uny/pkg/unypkg/{bin,lib} as symlinks from self-update; replace cleanly.
    rm -rf /uny/pkg/unypkg/bin /uny/pkg/unypkg/lib /uny/pkg/unypkg/keys /uny/pkg/unypkg/inst
    cp -a "$UNY_UNYPKG_DIR"/* /uny/pkg/unypkg/
fi
chmod +x /uny/pkg/unypkg/bin/unyp /uny/pkg/unypkg/bin/unyc
ln -sf /uny/pkg/unypkg/bin/unyp /bin/unyp
ln -sf /uny/pkg/unypkg/bin/unyc /bin/unyc
ln -sf /uny/pkg/unypkg/lib/core.sh /uny/git/unypkg/lib/core.sh
cp -a "${tree_root}/tend/pollinate.sh" /uny/git/tree/tend/pollinate.sh
for dir in pkg git etc build ver; do
    ln -sfn "/$dir" "/uny/uny/$dir"
done
ln -sfn /nux /uny/uny/nux

source /uny/git/tree/tend/pollinate.sh
uny_auto_github_conf
uny_build_date

# Repair any stale /uny/pkg/<dep>/<old-ver>/bin/<interp> shebangs already present in trunk (e.g. automake/aclocal).
if [[ -d /uny/pkg ]]; then
    while IFS= read -r -d '' _bin_f; do
        uny_sanitize_shebang "$_bin_f" "" 1
    done < <(find /uny/pkg/ -mindepth 4 -maxdepth 4 -path '*/bin/*' -type f -print0)
fi

# Source bud metadata and hooks (pkgname, pkggit, uny_bdeps, uny_rdeps, uny_lib_splits, pkg_fetch, pkg_build)
declare -a uny_bdeps=()
declare -a UNY_BDEPS=()
# shellcheck disable=SC2034
declare -a uny_rdeps=()
# shellcheck disable=SC2034
uny_lib_splits=""
# shellcheck source=/dev/null
source "$bud_abs"
if [[ ${#uny_bdeps[@]} -eq 0 && ${#UNY_BDEPS[@]} -gt 0 ]]; then
    uny_bdeps=("${UNY_BDEPS[@]}")
fi

if [[ -d "${tree_root}/harvest" ]]; then
    mkdir -p /uny/cache
    if [[ -s "${tree_root}/harvest/fresh-fruits.idx" ]]; then
        cp -f "${tree_root}/harvest/fresh-fruits.idx" /uny/cache/fresh-fruits.idx
        cp -f "${tree_root}/harvest/fresh-fruits.idx" /uny/cache/fruits.idx
        [[ -s "${tree_root}/harvest/fresh-fruits.idx.minisig" ]] && cp -f "${tree_root}/harvest/fresh-fruits.idx.minisig" /uny/cache/fresh-fruits.idx.minisig
        # Mark the index fresh so unyp skips uny_refresh_index(), which would clobber the checked-out harvest index with a stale raw.githubusercontent.com CDN copy.
        export _UNY_INDEX_REFRESHED=1
    fi
    if [[ -s "${tree_root}/harvest/stored-fruits.idx" ]]; then
        cp -f "${tree_root}/harvest/stored-fruits.idx" /uny/cache/stored-fruits.idx
        [[ -s "${tree_root}/harvest/stored-fruits.idx.minisig" ]] && cp -f "${tree_root}/harvest/stored-fruits.idx.minisig" /uny/cache/stored-fruits.idx.minisig
        export _UNY_STORED_REFRESHED=1
    fi
fi

if [[ "$pkgname" == "glibc" ]] && [[ ! -d /uny/pkg/python ]] && command -v unyp >/dev/null 2>&1; then
    unyp install python
fi

if [[ -n "${uny_bdeps[*]:-}" ]] && command -v unyp >/dev/null 2>&1; then
    pkg_has_split() {
        local p="$1" v="${2:-}" sp="${3:-dev}"
        local idx="${tree_root}/harvest/fresh-fruits.idx"
        [[ -f "$idx" ]] || idx="${tree_root}/harvest/stored-fruits.idx"
        [[ -f "$idx" ]] || return 1
        awk -v p="$p" -v v="$v" -v sp="$sp" '
            BEGIN { RS=""; FS="\n"; has=0 }
            {
                cp=""; cv=""; ca=""
                for (i = 1; i <= NF; i++) {
                    if (substr($i, 1, 2) == "P:") cp = substr($i, 3)
                    else if (substr($i, 1, 2) == "V:") cv = substr($i, 3)
                    else if (substr($i, 1, 2) == "A:") ca = substr($i, 3)
                }
                if (cp == p && (v == "" || cv == v)) {
                    if (index(" " ca " ", " " sp " ") > 0) has = 1
                }
            }
            END { exit(has ? 0 : 1) }
        ' "$idx"
    }
    pkg_has_dev_split() {
        pkg_has_split "$1" "${2:-}" dev
    }
    pkg_latest_idx_ver() {
        local p="$1"
        local idx="${tree_root}/harvest/fresh-fruits.idx"
        [[ -f "$idx" ]] || idx="/uny/cache/fresh-fruits.idx"
        [[ -f "$idx" ]] || return 0
        awk -v p="$p" '
            BEGIN { RS=""; FS="\n" }
            {
                cp=""; cv=""
                for (i = 1; i <= NF; i++) {
                    if (substr($i, 1, 2) == "P:") cp = substr($i, 3)
                    else if (substr($i, 1, 2) == "V:") cv = substr($i, 3)
                }
                if (cp == p && cv != "") ver = cv
            }
            END { if (ver != "") print ver }
        ' "$idx"
    }
    declare -a missing_deps=()
    declare -a stage_deps=()
    for dep in "${uny_bdeps[@]}"; do
        if [[ "$dep" == */* ]]; then
            dep_pkg="${dep%%/*}"
            dep_ver="${dep#*/}"
            stage_deps+=("$dep")
            if [[ "$dep_pkg" == "glibc" ]] && ! compgen -G "/uny/pkg/${dep_pkg}/${dep_ver}*/lib/crt1.o" >/dev/null; then
                missing_deps+=("${dep_pkg}/${dep_ver}/dev")
            elif ! compgen -G "/uny/pkg/${dep_pkg}/${dep_ver}*/include" >/dev/null && ! compgen -G "/uny/pkg/${dep_pkg}/${dep_ver}*/lib/pkgconfig" >/dev/null; then
                missing_deps+=("${dep_pkg}/${dep_ver}/dev")
            fi
        else
            stage_deps+=("$dep")
            fresh_ver="$(pkg_latest_idx_ver "$dep")"
            if [[ -n "$fresh_ver" ]]; then
                if [[ "$dep" == "glibc" ]] && [[ ! -e "/uny/pkg/${dep}/${fresh_ver}/lib/crt1.o" || ! -e "/uny/pkg/${dep}/${fresh_ver}/lib/libc.so.6" ]]; then
                    missing_deps+=("${dep}/${fresh_ver}:lib" "${dep}/${fresh_ver}:dev")
                elif [[ ! -d "/uny/pkg/${dep}/${fresh_ver}/include" && ! -d "/uny/pkg/${dep}/${fresh_ver}/lib/pkgconfig" ]]; then
                    if pkg_has_dev_split "$dep" "$fresh_ver"; then
                        if pkg_has_split "$dep" "$fresh_ver" lib; then
                            missing_deps+=("${dep}/${fresh_ver}:lib")
                        fi
                        missing_deps+=("${dep}/${fresh_ver}:dev")
                        if [[ ! -d "/uny/pkg/${dep}/${fresh_ver}/bin" ]]; then
                            missing_deps+=("${dep}/${fresh_ver}:run")
                        fi
                    elif [[ ! -d "/uny/pkg/${dep}/${fresh_ver}" ]]; then
                        missing_deps+=("${dep}/${fresh_ver}")
                    fi
                fi
            elif [[ "$dep" == "glibc" ]] && ! compgen -G "/uny/pkg/${dep}/*/lib/crt1.o" >/dev/null; then
                missing_deps+=("${dep}/latest/dev")
            elif ! compgen -G "/uny/pkg/${dep}/*/include" >/dev/null && ! compgen -G "/uny/pkg/${dep}/*/lib/pkgconfig" >/dev/null; then
                missing_deps+=("${dep}/latest/dev")
            fi
        fi
    done
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        unyp install "${missing_deps[@]}"
    fi

    # Ensure transitive runtime deps also have -dev headers/.pc files for pkg-config Requires.private
    declare -a rdep_queue=()
    for dep in "${stage_deps[@]}"; do
        rdep_queue+=("${dep%%/*}")
    done
    declare -A seen_rdeps=()
    declare -a missing_dev_rdeps=()
    while [[ ${#rdep_queue[@]} -gt 0 ]]; do
        cur_dep="${rdep_queue[0]}"
        rdep_queue=("${rdep_queue[@]:1}")
        [[ -n "$cur_dep" && -z "${seen_rdeps[$cur_dep]:-}" ]] || continue
        seen_rdeps["$cur_dep"]=1
        for rdep_file in "/uny/pkg/${cur_dep}/"*/meta/rdep; do
            [[ -s "$rdep_file" ]] || continue
            while IFS= read -r rline || [[ -n "$rline" ]]; do
                rline="${rline#unypkg/}"
                rpkg="${rline%%/*}"
                [[ -n "$rpkg" && -z "${seen_rdeps[$rpkg]:-}" ]] || continue
                rdep_queue+=("$rpkg")
                if [[ "$rpkg" == "glibc" ]] && ! compgen -G "/uny/pkg/${rpkg}/*/lib/crt1.o" >/dev/null; then
                    missing_dev_rdeps+=("${rpkg}/latest/dev")
                elif ! compgen -G "/uny/pkg/${rpkg}/*/include" >/dev/null && ! compgen -G "/uny/pkg/${rpkg}/*/lib/pkgconfig" >/dev/null; then
                    missing_dev_rdeps+=("${rpkg}/latest/dev")
                fi
            done <"$rdep_file"
        done
    done
    if [[ ${#missing_dev_rdeps[@]} -gt 0 ]]; then
        unyp install "${missing_dev_rdeps[@]}"
    fi
fi

# Always ensure the latest installed version of glibc, gcc (and any declared bdeps) has its :dev split.
# trunk-* can carry a newer :lib-only glibc/<ver> or gcc/<ver> alongside an older full dir;
# uny_stage_build_deps picks the newest directory, so even zero-bdep flowers (e.g. linux-api-headers) need :dev.
declare -a ensure_latest_dev=()
declare -A checked_latest_dev=()
for dep in "${stage_deps[@]+"${stage_deps[@]}"}" glibc gcc pkgconf; do
    dep_pkg="${dep%%/*}"
    [[ -n "$dep_pkg" && -z "${checked_latest_dev[$dep_pkg]:-}" ]] || continue
    checked_latest_dev["$dep_pkg"]=1
    [[ "$dep" == */* ]] && continue
    latest_dep_dir="$(uny_latest_pkg_dir "$dep_pkg" 2>/dev/null || true)"
    [[ -n "$latest_dep_dir" && -d "$latest_dep_dir" ]] || continue
    latest_dep_ver="$(basename "$latest_dep_dir")"
    if [[ "$dep_pkg" == "glibc" ]]; then
        if [[ ! -e "${latest_dep_dir}/lib/libc.so.6" ]]; then
            ensure_latest_dev+=("glibc/${latest_dep_ver}:lib")
        fi
        if [[ ! -e "${latest_dep_dir}/lib/crt1.o" ]]; then
            ensure_latest_dev+=("glibc/${latest_dep_ver}:dev")
        fi
    elif [[ "$dep_pkg" == "gcc" ]]; then
        if [[ ! -e "${latest_dep_dir}/lib/libgomp.so.1" ]]; then
            ensure_latest_dev+=("gcc/${latest_dep_ver}:lib-gomp")
        fi
        if [[ ! -e "${latest_dep_dir}/lib/libatomic.so.1" ]]; then
            ensure_latest_dev+=("gcc/${latest_dep_ver}:lib-atomic")
        fi
        if [[ ! -e "${latest_dep_dir}/lib/libgcc_s.so" || ! -e "${latest_dep_dir}/lib/libgcc_s_asneeded.so" ]]; then
            ensure_latest_dev+=("gcc/${latest_dep_ver}:dev")
        fi
    elif [[ "$dep_pkg" == "pkgconf" ]]; then
        if [[ ! -e "${latest_dep_dir}/share/aclocal/pkg.m4" ]]; then
            ensure_latest_dev+=("pkgconf/${latest_dep_ver}:dev")
        fi
    elif [[ ! -d "${latest_dep_dir}/include" && ! -d "${latest_dep_dir}/lib/pkgconfig" ]]; then
        if pkg_has_split "$dep_pkg" "$latest_dep_ver" dev; then
            ensure_latest_dev+=("${dep_pkg}/${latest_dep_ver}:dev")
        elif pkg_has_dev_split "$dep_pkg"; then
            ensure_latest_dev+=("${dep_pkg}/latest/dev")
        fi
    fi
done
if [[ ${#ensure_latest_dev[@]} -gt 0 ]]; then
    unyp install "${ensure_latest_dev[@]}"
fi

mkdir -pv /uny/sources
cd /uny/sources

if [[ -n "${UNY_PREFETCHED_DIR:-}" && -d "$UNY_PREFETCHED_DIR" ]]; then
    echo "Using prefetched pollen sources from $UNY_PREFETCHED_DIR..."
    if [[ -f "${UNY_PREFETCHED_DIR}/fetch-meta.env" ]]; then
        # shellcheck source=/dev/null
        source "${UNY_PREFETCHED_DIR}/fetch-meta.env"
        export latest_ver latest_commit_id UNY_PKG_REV UNY_POLLEN_TARBALL
    fi
    if [[ -n "${UNY_POLLEN_TARBALL:-}" && -f "${UNY_PREFETCHED_DIR}/${UNY_POLLEN_TARBALL}" ]]; then
        cp -a "${UNY_PREFETCHED_DIR}/${UNY_POLLEN_TARBALL}" /uny/sources/
        tar --auto-compress -xf "/uny/sources/${UNY_POLLEN_TARBALL}" -C /uny/sources/
    else
        cp -a "${UNY_PREFETCHED_DIR}"/* /uny/sources/
    fi
    rm -f /uny/sources/fetch-meta.env
else
    echo "ERROR: UNY_PREFETCHED_DIR is required for offline flower.sh builds. Run tend/fetch-pollen.sh first." >&2
    exit 1
fi

# Determine next package revision (-1, -2, ...) from harvest/stored-fruits.idx and existing releases
fruits_repo="${UNY_FRUITS_REPO:-unypkg/fruits}"
if [[ -z "${UNY_PKG_REV:-}" && -n "${latest_ver:-}" ]]; then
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
    UNY_PKG_REV="$((max_rev + 1))"
    export UNY_PKG_REV
fi

# Export flower directory inside chroot (so sibling helpers resolve) and run offline build
bud_dir="$(dirname "$bud_abs")"
bud_base="$(basename "$bud_abs")"
rm -rf /uny/build/active-bud
mkdir -p /uny/build/active-bud
if [[ -f "${bud_dir}/../flower.sh" ]]; then
    cp -a "${bud_dir}/.."/. /uny/build/active-bud/
    bud_base="$(basename "$bud_dir")/${bud_base}"
else
    cp -a "$bud_dir"/. /uny/build/active-bud/
fi
cat >/uny/build/active-env.sh <<EOF
export pkgname="$pkgname"
export UNY_BDEPS_STR="${uny_bdeps[*]:-}"
export UNY_RUN_TESTS="${UNY_RUN_TESTS:-no}"
export UNY_BUD_BASE="$bud_base"
export UNY_PKG_REV="${UNY_PKG_REV:-}"
export UNY_OFFLINE_BUILD="${UNY_OFFLINE_BUILD:-yes}"
EOF

run_build_cmd=(unyc)
if [[ "${UNY_OFFLINE_BUILD:-yes}" == "yes" ]] && command -v unshare >/dev/null 2>&1; then
    if unshare -n true 2>/dev/null; then
        echo "Running flower.sh pkg_build() inside network-isolated namespace (unshare -n, lo up)..."
        run_build_cmd=(unshare -n sh -c 'ip link set lo up 2>/dev/null || ifconfig lo up 2>/dev/null || true; exec unyc')
    fi
fi

"${run_build_cmd[@]}" <<'UNYEOF'
set -e
source /uny/git/tree/tend/pollinate.sh
source /uny/build/active-env.sh
# shellcheck source=/dev/null
source "/uny/build/active-bud/${UNY_BUD_BASE}"

uny_prepare_build
# shellcheck disable=SC2086
uny_stage_build_deps "$pkgname" ${UNY_BDEPS_STR}

pkg_build

uny_finalize_pkg
uny_finish_build
UNYEOF

if [[ -n "${latest_ver:-}" && -n "${UNY_PKG_REV:-}" && -d "/uny/pkg/${pkgname}/${latest_ver}-${UNY_PKG_REV}" ]]; then
    pkg_built_dir="/uny/pkg/${pkgname}/${latest_ver}-${UNY_PKG_REV}"
else
    pkg_built_dir="$(find /uny/pkg/"$pkgname" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
fi

# Enforce $ORIGIN-only RPATH/RUNPATH hygiene on the host (patchelf is not in /uny)
# Run before the chroot ldd check so leaked /uny/pkg/* RPATHs cannot mask missing dep/ symlinks.
if [[ -n "$pkg_built_dir" && -d "$pkg_built_dir" ]]; then
    if ! command -v patchelf >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1; then
        apt-get -o Acquire::http::Timeout=15 -o Acquire::Retries=2 update >/dev/null 2>&1 || true
        apt-get -o Acquire::http::Timeout=15 -o Acquire::Retries=2 install -y --no-install-recommends patchelf >/dev/null 2>&1 || true
    fi
    if ! command -v patchelf >/dev/null 2>&1; then
        echo "ERROR: patchelf is required to sanitize RPATH/RUNPATH on built fruits." >&2
        exit 1
    fi
    uny_sanitize_rpath "$pkg_built_dir"
    uny_verify_rpath "$pkg_built_dir"
    uny_sanitize_interp "$pkg_built_dir"
    uny_verify_interp "$pkg_built_dir"
fi

# Verify built package inside chroot (symlinks + ldd)
unyc <<UNYVERIFY
set -e
source /uny/git/unypkg/lib/core.sh
echo "Verifying built ELF binaries for $pkgname (${pkg_built_dir##*/})..."
checked_elfs=0
for elf in "${pkg_built_dir}"/{bin,lib}/*; do
    uny_is_elf "\$elf" || continue
    checked_elfs=\$((checked_elfs + 1))
    missing="\$(ldd "\$elf" 2>/dev/null | grep 'not found' || true)"
    if [[ -n "\$missing" ]]; then
        echo "MISSING LIB in \$elf: \$missing" >&2
        exit 1
    fi
done
echo "ELF verification passed for $pkgname (checked \$checked_elfs binaries)."
UNYVERIFY

if [[ -n "$pkg_built_dir" ]]; then
    pkg_built_ver="$(basename "$pkg_built_dir")"
    if [[ -f "${tree_root}/tend/check-abi.py" ]]; then
        if ! command -v abidiff >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1; then
            apt-get -o Acquire::http::Timeout=15 -o Acquire::Retries=2 update >/dev/null 2>&1 || true
            apt-get -o Acquire::http::Timeout=15 -o Acquire::Retries=2 install -y --no-install-recommends abigail-tools >/dev/null 2>&1 || true
        fi
        idx_for_abi="${tree_root}/harvest/fresh-fruits.idx"
        [[ -f "$idx_for_abi" ]] || idx_for_abi="/uny/cache/fresh-fruits.idx"
        abi_allow_bump="${UNY_ABI_ALLOW_BUMP:-${allow_abi_bump:-no}}"
        if [[ -f "${bud_dir}/abi-bump" ]]; then
            abi_allow_bump="yes"
        fi
        UNY_ABI_ALLOW_BUMP="$abi_allow_bump" python3 "${tree_root}/tend/check-abi.py" "$pkgname" "$pkg_built_dir" --idx "$idx_for_abi"
    fi
    if [[ -n "${latest_commit_id:-}" ]]; then
        mkdir -p "${pkg_built_dir}/meta"
        printf '%s\n' "$latest_commit_id" >"${pkg_built_dir}/meta/commit"
    fi
    fruits_out_dir="${UNY_ARTIFACT_DIR:-/tmp/uny-fruits-out}"
    mkdir -p "$fruits_out_dir"
    if [[ "${uny_split_fruits:-yes}" == "yes" ]]; then
        uny_pack_split_fruits "$pkgname" "$pkg_built_ver" "$fruits_out_dir"
    else
        tar --zstd -cpf "${fruits_out_dir}/${pkgname}-${pkg_built_ver}.tar.zst" -C "$pkg_built_dir" .
        (cd "$fruits_out_dir" && sha256sum "${pkgname}-${pkg_built_ver}.tar.zst" >"${pkgname}-${pkg_built_ver}.sha256")
    fi
    cp -a /uny/build/logs/"${pkgname}"-*.log "$fruits_out_dir/" 2>/dev/null || true

    if [[ "${UNY_PUBLISH_FRUITS:-no}" == "yes" && -n "${GH_TOKEN:-}" ]]; then
        fruits_repo="${UNY_FRUITS_REPO:-unypkg/fruits}"
        release_tag="${pkgname}-${pkg_built_ver}"
        release_flags=(--generate-notes)
        [[ "$UNY_TEST_MODE" == "yes" ]] && release_flags+=(--prerelease)
        mapfile -t release_assets < <(find "$fruits_out_dir" -maxdepth 1 -type f \( -name "${pkgname}-${pkg_built_ver}.tar.zst" -o -name "${pkgname}-*-${pkg_built_ver}.tar.zst" \) | sort)
        gh -R "$fruits_repo" release delete "$release_tag" -y >/dev/null 2>&1 || true
        gh -R "$fruits_repo" release create "$release_tag" "${release_flags[@]}" \
            "${release_assets[@]}" "$fruits_out_dir/${pkgname}-${pkg_built_ver}.sha256"
    fi
fi

echo "Build finished for $pkgname ($latest_ver) under /uny/pkg/$pkgname/"
