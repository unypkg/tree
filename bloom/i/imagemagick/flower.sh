#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="imagemagick"

uny_bdeps=("glibc" "linux-api-headers" "curl" "libpng" "libjpeg-turbo" "libtiff" "libwebp" "freetype" "libxml2" "libtool")

pkg_build() {
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/uny/etc \
        --enable-hdri \
        --with-modules \
        --without-perl \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
