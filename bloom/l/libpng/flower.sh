#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libpng"

uny_bdeps=("glibc" "linux-api-headers" "zlib")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" --disable-static

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
