#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="zip"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    make -j"$(nproc)" -f unix/Makefile generic CC="gcc -std=gnu89"

    make -j"$(nproc)" prefix=/uny/pkg/"$pkgname"/"$pkgver" -f unix/Makefile install

    ####################################################
}
