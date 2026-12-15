#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="yasm"

uny_bdeps=("glibc" "linux-api-headers" "python")

pkg_build() {
    export CFLAGS="${CFLAGS:-} -std=gnu17"

    ./autogen.sh

    sed -i 's#) ytasm.*#)#' Makefile.in

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
