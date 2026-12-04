#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libnsl"
pkggit="https://github.com/thkukuk/libnsl.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "libtirpc")

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc/uny \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
