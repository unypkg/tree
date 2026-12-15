#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="lmdb"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    XCFLAGS=-fPIC make -j"$(nproc)"
    make -j"$(nproc)" test
    make prefix=/uny/pkg/"$pkgname"/"$pkgver" install

    ####################################################
}
