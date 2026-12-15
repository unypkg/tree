#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libbcrypt"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    make -j"$(nproc)"

    mkdir -p /uny/pkg/"$pkgname"/"$pkgver"/{lib,include}

    cp bcrypt.h /uny/pkg/"$pkgname"/"$pkgver"/include
    cp bcrypt.a /uny/pkg/"$pkgname"/"$pkgver"/lib/libbcrypt.a

    ####################################################
}
