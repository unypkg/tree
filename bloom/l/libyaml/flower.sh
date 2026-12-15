#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libyaml"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    autoreconf -fvi

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
