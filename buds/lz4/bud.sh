#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="lz4"
pkggit="https://github.com/lz4/lz4.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_build() {
    unset LD_RUN_PATH

    make BUILD_STATIC=no PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -j"$(nproc)"
    make -j1 check
    make BUILD_STATIC=no PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -j"$(nproc)" install

    ####################################################
}
