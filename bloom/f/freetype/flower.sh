#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="freetype"

uny_bdeps=("glibc" "linux-api-headers" "libpng")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-freetype-config \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
