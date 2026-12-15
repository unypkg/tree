#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="icu"

uny_bdeps=("glibc" "linux-api-headers" "python")

pkg_build() {
    cd icu4c/source || exit

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
