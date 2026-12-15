#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="ghostscript"

uny_bdeps=("glibc" "linux-api-headers" "fontconfig" "freetype" "libjpeg-turbo" "libpng" "libtiff" "libwebp" "zlib")

pkg_build() {
    ./autogen.sh \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-compile-inits \
        --with-system-libtiff

    make -j"$(nproc)"
    make -j"$(nproc)" so

    make -j"$(nproc)" install
    make -j"$(nproc)" soinstall &&
        install -v -m644 base/*.h /uny/pkg/"$pkgname"/"$pkgver"/include/ghostscript &&
        ln -sfvn ghostscript /uny/pkg/"$pkgname"/"$pkgver"/include/ps

    ####################################################
}
