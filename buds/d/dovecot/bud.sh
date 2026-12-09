#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="dovecot"
pkggit="https://github.com/dovecot/core.git refs/tags/*"
tag_filter="refs/tags/[0-9]+\.[0-9]+(\.[0-9]+)*$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "zlib" "bzip2" "zstd" "lz4" "icu" "sqlite" "libxcrypt" "autoconf" "automake" "libtool" "pkgconf")

pkg_build() {
    if ! command -v wget >/dev/null 2>&1; then
        mkdir -p /tmp/bin
        cat >/tmp/bin/wget <<'WGETEOF'
#!/bin/sh
out=""
url=""
while [ $# -gt 0 ]; do
    case "$1" in
        -O) out="$2"; shift 2 ;;
        -O*) out="${1#-O}"; shift ;;
        -*) shift ;;
        *) url="$1"; shift ;;
    esac
done
if [ -n "$out" ]; then
    exec curl -fsSL -o "$out" "$url"
else
    exec curl -fsSLO "$url"
fi
WGETEOF
        chmod +x /tmp/bin/wget
        export PATH="/tmp/bin:$PATH"
    fi
    ./autogen.sh
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
