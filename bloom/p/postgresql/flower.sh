#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="postgresql"

uny_bdeps=("glibc" "linux-api-headers" "icu" "readline" "zlib" "openssl" "pkgconf")

pkg_build() {
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-openssl \
        --with-icu

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
