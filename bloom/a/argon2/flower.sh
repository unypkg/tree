#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="argon2"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    #./configure \
    #    --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)" LIBRARY_REL="lib" PREFIX=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)" LIBRARY_REL="lib" PREFIX=/uny/pkg/"$pkgname"/"$pkgver" install 

    ####################################################
}
