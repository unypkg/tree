#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libuv"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    sh autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
