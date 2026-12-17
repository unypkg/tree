#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dovecot"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "zlib" "bzip2" "zstd" "lz4" "icu" "sqlite" "libxcrypt" "curl" "python" "perl" "autoconf" "automake" "libtool" "pkgconf")

pkg_build() {
    ./autogen.sh
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    # shellcheck disable=SC2016
    sed -i 's/rm -f \$(UCD_FILES)/true/' src/lib/Makefile
    local ucd_ver
    ucd_ver="$(sed -n 's/^UCD_VERSION[[:space:]]*=[[:space:]]*//p' src/lib/Makefile | head -n 1 | tr -d '[:space:]')"
    [[ -n "$ucd_ver" ]] && touch "src/lib/ucd-${ucd_ver}.stamp"

    make -j"$(nproc)" WGET=false
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
