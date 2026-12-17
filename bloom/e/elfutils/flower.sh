#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="elfutils"

uny_bdeps=("glibc" "linux-api-headers" "curl" "libarchive" "zlib")

pkg_build() {
    autoreconf -i -f

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-maintainer-mode \
        --disable-debuginfod \
        --disable-nls \
        --program-prefix="eu-"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
