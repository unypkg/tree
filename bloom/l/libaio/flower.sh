#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libaio"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    sed -i '/install.*libaio.a/s/^/#/' src/Makefile

    #./configure \
    #    --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)" prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)" prefix=/uny/pkg/"$pkgname"/"$pkgver" install

    ####################################################
}
