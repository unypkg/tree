#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libaio"
pkggit="https://pagure.io/libaio.git refs/tags/libaio-*"
tag_filter="libaio-[0-9.-]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_build() {
    unset LD_RUN_PATH

    sed -i '/install.*libaio.a/s/^/#/' src/Makefile

    #./configure \
    #    --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)" prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)" prefix=/uny/pkg/"$pkgname"/"$pkgver" install

    ####################################################
}
