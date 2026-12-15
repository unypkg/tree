#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="boost"

uny_bdeps=("glibc" "linux-api-headers" "icu" "python")

pkg_build() {
    ./bootstrap.sh --prefix=/uny/pkg/"$pkgname"/"$pkgver" --with-python=python3
    ./b2 stage -j"$(nproc)" threading=multi link=shared

    ./b2 install threading=multi link=shared

    ####################################################
}
