#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="fontconfig"
pkggit="https://gitlab.freedesktop.org/fontconfig/fontconfig.git refs/tags/*"
tag_filter="refs/tags/[0-9]+\.[0-9]+(\.[0-9]+)*$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    make -j"$(nproc)" check 
    make -j"$(nproc)" install

    ####################################################
}
