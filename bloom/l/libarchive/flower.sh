#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libarchive"

uny_bdeps=("glibc" "linux-api-headers" "libxml2" "pcre2" "xz" "zlib" "zstd")

pkg_build() {
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
