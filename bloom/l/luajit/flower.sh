#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="luajit"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    make -j"$(nproc)" PREFIX=/uny/pkg/"$pkgname"/"$pkgver"
    make install PREFIX=/uny/pkg/"$pkgname"/"$pkgver"
}
