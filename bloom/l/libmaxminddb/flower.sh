#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libmaxminddb"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    ./bootstrap

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    make -j"$(nproc)" check 
    make -j"$(nproc)" install

    ####################################################
}
