#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libwebp"
pkggit="https://chromium.googlesource.com/webm/libwebp refs/tags/*"
tag_filter="v[0-9.]*$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "libpng" "libjpeg-turbo" "libtiff")

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-libwebpmux \
        --enable-libwebpdemux \
        --enable-libwebpdecoder \
        --enable-libwebpextras \
        --enable-swap-16bit-csp \
        --disable-static

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
