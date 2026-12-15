#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="expat"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/"$pkgname"

    make -j"$(nproc)"
    make -j"$(nproc)" check
    make install

    ####################################################
}
