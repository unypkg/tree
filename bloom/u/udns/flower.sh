#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="udns"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    CFLAGS="${CFLAGS:-} -O2 -std=gnu89" ./configure
    #    --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    ranlib libudns.a

    make -j"$(nproc)" shared

    mkdir -p /uny/pkg/"$pkgname"/"$pkgver"/{include,lib}
    cp -a udns.h /uny/pkg/"$pkgname"/"$pkgver"/include
    cp -a libudns* /uny/pkg/"$pkgname"/"$pkgver"/lib

    ####################################################
}
