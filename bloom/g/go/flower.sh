#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="go"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    cd /sources || exit
    mkdir -pv /uny/pkg/"$pkgname"
    mv go-"${pkgver%-*}" /uny/pkg/"$pkgname"/"$pkgver"

    ####################################################
}
