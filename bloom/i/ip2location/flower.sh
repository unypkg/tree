#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="ip2location"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    autoreconf -i -v --force

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
