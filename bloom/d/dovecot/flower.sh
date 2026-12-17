#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dovecot"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "zlib" "bzip2" "zstd" "lz4" "icu" "sqlite" "libxcrypt" "curl" "python" "perl" "autoconf" "automake" "libtool" "pkgconf")

pkg_build() {
    ./autogen.sh
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)" WGET=false
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
