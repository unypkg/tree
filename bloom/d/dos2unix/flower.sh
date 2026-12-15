#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dos2unix"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    cat Makefile | sed "s|prefix.*=.*/usr|prefix=|g" -i Makefile

    make -j"$(nproc)"
    make -j"$(nproc)" check

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"
    make DESTDIR=/uny/pkg/"$pkgname"/"$pkgver" install

    ####################################################
}
