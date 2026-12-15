#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="linux-api-headers"

uny_bdeps=()

pkg_build() {
    make mrproper
    make headers

    find usr/include -type f ! -name '*.h' -delete
    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"
    cp -rv usr/include /uny/pkg/"$pkgname"/"$pkgver"
}
