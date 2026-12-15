#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="lz4"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    make BUILD_STATIC=no PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -j"$(nproc)"
    make -j1 check
    make BUILD_STATIC=no PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -j"$(nproc)" install

    ####################################################
}
