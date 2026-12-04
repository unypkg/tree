#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libnftnl"
pkggit="https://git.netfilter.org/libnftnl refs/tags/*"
tag_filter="libnftnl-[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "libmnl")

pkg_build() {
    unset LD_RUN_PATH

    sh autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
