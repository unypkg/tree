#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libwebp"

uny_bdeps=("glibc" "linux-api-headers" "libpng" "libjpeg-turbo" "libtiff" "zlib")

pkg_build() {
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
