#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="crowdsec-openresty-bouncer"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    make BUILD_VERSION=v"$pkgver" release

    tar xzvf "$pkgname".tgz
    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"
    cp -a "$pkgname"-v*/* /uny/pkg/"$pkgname"/"$pkgver"/

    ####################################################
}
