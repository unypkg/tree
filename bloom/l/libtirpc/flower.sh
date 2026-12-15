#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libtirpc"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/uny/etc \
        --disable-static \
        --disable-gssapi

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
