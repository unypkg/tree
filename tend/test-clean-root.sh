#!/bin/sh
# shellcheck disable=SC2016
set -eu

if [ "$(id -u)" -ne 0 ]; then
    printf 'ERROR: test-clean-root.sh must run as root\n' >&2
    exit 1
fi

TREE_ROOT=$(pwd)
UNYPKG_SRC="${UNY_UNYPKG_DIR:-${TREE_ROOT}/_unypkg}"
UNYPKG_REF="${UNY_UNYPKG_REF:-release}"

root_a=$(mktemp -d)
root_b=$(mktemp -d)

cleanup() {
    rm -rf "$root_a" "$root_b"
}
trap cleanup EXIT

bootstrap_root() {
    target_root="$1"
    mkdir -p \
        "${target_root}/pkg/unypkg" \
        "${target_root}/etc" \
        "${target_root}/build" \
        "${target_root}/ver" \
        "${target_root}/tmp" \
        "${target_root}/dev" \
        "${target_root}/proc" \
        "${target_root}/sys" \
        "${target_root}/run" \
        "${target_root}/git" \
        "${target_root}/uny/paths" \
        "${target_root}/uny/root" \
        "${target_root}/usr/bin"

    if [ -d "${UNYPKG_SRC}/bin" ] && [ -d "${UNYPKG_SRC}/lib" ]; then
        cp -a "${UNYPKG_SRC}/." "${target_root}/pkg/unypkg/"
    else
        git clone --depth 1 --branch "$UNYPKG_REF" https://github.com/unypkg/unypkg.git "${target_root}/pkg/unypkg"
    fi
    chmod +x "${target_root}/pkg/unypkg/bin/"*
    if [ -d "${target_root}/pkg/unypkg/keys" ]; then
        mkdir -p "${target_root}/etc/unypkg/keys"
        cp -a "${target_root}/pkg/unypkg/keys/." "${target_root}/etc/unypkg/keys/"
    fi

    mkdir -p /uny
    unshare -m sh -eu -c '
        target="$1"
        mount --bind "$target" /uny
        ln -sfn /uny/etc /etc/uny 2>/dev/null || true
        UNY_KEYS_DIR=/nonexistent /uny/pkg/unypkg/bin/unyp install rsign2
        rm -f /uny/cache/fresh-fruits.idx /uny/cache/fruits.idx
    ' sh "$target_root"
}

assert_verify_zero() {
    verify_out="$1"
    printf '%s\n' "$verify_out" | awk '
    BEGIN {
        bs = -1; ml = -1; mi = -1; br = -1; ms = -1
    }
    {
        for (i = 1; i <= NF; i++) {
            if ($i ~ /^broken_symlinks=/) { split($i, a, "="); bs = a[2] + 0 }
            else if ($i ~ /^missing_libs=/) { split($i, a, "="); ml = a[2] + 0 }
            else if ($i ~ /^missing_interps=/) { split($i, a, "="); mi = a[2] + 0 }
            else if ($i ~ /^bad_rpaths=/) { split($i, a, "="); br = a[2] + 0 }
            else if ($i ~ /^missing_splits=/) { split($i, a, "="); ms = a[2] + 0 }
        }
    }
    END {
        if (bs != 0 || ml != 0 || mi != 0 || br != 0 || ms != 0) {
            printf "ERROR: unyp verify non-zero: broken_symlinks=%d missing_libs=%d missing_interps=%d bad_rpaths=%d missing_splits=%d\n", bs, ml, mi, br, ms > "/dev/stderr"
            exit 1
        }
    }'
}

printf '=== Bootstrapping clean root A (%s) ===\n' "$root_a"
bootstrap_root "$root_a"

printf '=== Test 1: Clean-root lifecycle (unyp u, i, verify, rm, gc, verify) ===\n'
mkdir -p /uny
unshare -m sh -eu -c '
    target="$1"
    mount --bind "$target" /uny
    export PATH="/uny/nux/bin:/uny/pkg/unypkg/bin:${PATH}"

    update_out=$(UNY_REQUIRE_SIG=1 /uny/pkg/unypkg/bin/unyp u)
    printf "%s\n" "$update_out"
    [ -s /uny/cache/fruits.idx ] || { echo "ERROR: /uny/cache/fruits.idx missing" >&2; exit 1; }
    [ -s /uny/cache/fresh-fruits.idx.minisig ] || { echo "ERROR: /uny/cache/fresh-fruits.idx.minisig missing" >&2; exit 1; }

    openssl4_ver=$(awk "
        /^P:openssl\$/ { in_oss = 1; next }
        /^[[:space:]]*\$/ { in_oss = 0 }
        in_oss && /^V:4\\./ { print substr(\$0, 3); exit }
    " /uny/cache/fruits.idx)
    [ -n "$openssl4_ver" ] || { echo "ERROR: could not resolve openssl 4.x in fruits.idx" >&2; exit 1; }

    /uny/pkg/unypkg/bin/unyp i glibc:lib curl/latest gcc:lib-stdcxx openssl/3.5 "openssl/${openssl4_ver}"

    verify1=$(/uny/pkg/unypkg/bin/unyp verify || true)
    printf "verify1: %s\n" "$verify1"
    printf "%s\n" "$verify1" | grep -q "broken_symlinks=0"
    printf "%s\n" "$verify1" | grep -q "missing_libs=0"
    printf "%s\n" "$verify1" | grep -q "missing_interps=0"
    printf "%s\n" "$verify1" | grep -q "bad_rpaths=0"
    printf "%s\n" "$verify1" | grep -q "missing_splits=0"

    /uny/pkg/unypkg/bin/unyp rm curl
    /uny/pkg/unypkg/bin/unyp gc 1

    verify2=$(/uny/pkg/unypkg/bin/unyp verify || true)
    printf "verify2: %s\n" "$verify2"
    printf "%s\n" "$verify2" | grep -q "broken_symlinks=0"
    printf "%s\n" "$verify2" | grep -q "missing_libs=0"
    printf "%s\n" "$verify2" | grep -q "missing_interps=0"
    printf "%s\n" "$verify2" | grep -q "bad_rpaths=0"
    printf "%s\n" "$verify2" | grep -q "missing_splits=0"
' sh "$root_a"

# Also validate with awk helper
verify_a_out=$(unshare -m sh -eu -c 'mount --bind "$1" /uny && /uny/pkg/unypkg/bin/unyp verify || true' sh "$root_a")
assert_verify_zero "$verify_a_out"

printf '=== Bootstrapping clean root B (%s) ===\n' "$root_b"
bootstrap_root "$root_b"

hist_spec="${UNY_HISTORICAL_SPEC:-}"
if [ -z "$hist_spec" ]; then
    hist_spec=$(awk '
        NR == FNR {
            if (/^P:/) p = substr($0, 3)
            else if (/^V:/ && p == "curl") fresh_curl = substr($0, 3)
            else if (/^[[:space:]]*$/) p = ""
            next
        }
        /^P:/ { p = substr($0, 3); v = "" }
        /^V:/ { v = substr($0, 3) }
        /^A:/ {
            if (p == "curl" && v != "" && v != fresh_curl && $0 ~ /(^|[[:space:]]|:)run([[:space:]]|$)/) {
                hist = "curl/" v ":run"
            }
        }
        END {
            if (hist != "") print hist
        }
    ' "${TREE_ROOT}/harvest/fresh-fruits.idx" "${TREE_ROOT}/harvest/stored-fruits.idx")
fi
[ -n "$hist_spec" ] || {
    printf 'ERROR: no historical curl spec found in stored-fruits.idx\n' >&2
    exit 1
}

hist_pkg=${hist_spec%%/*}
hist_rest=${hist_spec#*/}
hist_ver=${hist_rest%%:*}

printf '=== Test 2: Historical pinned install (%s) in clean root B ===\n' "$hist_spec"
unshare -m sh -eu -c '
    target="$1"
    spec="$2"
    pkg="$3"
    ver="$4"
    mount --bind "$target" /uny
    export PATH="/uny/nux/bin:/uny/pkg/unypkg/bin:${PATH}"

    /uny/pkg/unypkg/bin/unyp u
    /uny/pkg/unypkg/bin/unyp i "$spec"

    [ -d "/uny/pkg/${pkg}/${ver}" ] || { printf "ERROR: expected /uny/pkg/%s/%s to exist\n" "$pkg" "$ver" >&2; exit 1; }
    verify_hist=$(/uny/pkg/unypkg/bin/unyp verify || true)
    printf "verify_hist: %s\n" "$verify_hist"
    printf "%s\n" "$verify_hist" | grep -q "broken_symlinks=0"
    printf "%s\n" "$verify_hist" | grep -q "missing_libs=0"
    printf "%s\n" "$verify_hist" | grep -q "missing_interps=0"
    printf "%s\n" "$verify_hist" | grep -q "bad_rpaths=0"
    printf "%s\n" "$verify_hist" | grep -q "missing_splits=0"
' sh "$root_b" "$hist_spec" "$hist_pkg" "$hist_ver"

printf 'test-clean-root: OK\n'
