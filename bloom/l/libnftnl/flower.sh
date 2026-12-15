#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libnftnl"

uny_bdeps=("glibc" "linux-api-headers" "libmnl")

pkg_build() {
    sh autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
