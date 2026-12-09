#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="dovecot"
pkggit="https://github.com/dovecot/core.git refs/tags/*"
tag_filter="refs/tags/[0-9]+\.[0-9]+(\.[0-9]+)*$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "zlib" "bzip2" "zstd" "lz4" "icu" "sqlite" "libxcrypt" "autoconf" "automake" "libtool" "pkgconf")

pkg_build() {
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
