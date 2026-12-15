#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libnsl"

uny_bdeps=("glibc" "linux-api-headers" "libtirpc")

pkg_build() {
    ./autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/uny/etc \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
