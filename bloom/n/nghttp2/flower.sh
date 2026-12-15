#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="nghttp2"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static  \
        --enable-lib-only \
        --docdir=/usr/share/doc/nghttp2

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
