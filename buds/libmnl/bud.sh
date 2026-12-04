#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libmnl"
pkggit="https://git.netfilter.org/libmnl refs/tags/*"
tag_filter="libmnl-[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_build() {
    unset LD_RUN_PATH

    sh autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
