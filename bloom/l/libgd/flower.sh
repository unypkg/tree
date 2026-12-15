#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libgd"

uny_bdeps=("glibc" "linux-api-headers" "cmake" "libpng" "libjpeg-turbo" "libtiff" "libwebp" "freetype" "zlib")

pkg_build() {
    webp_include_dir=(/uny/pkg/libwebp/*/include/webp)

    cmake \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INCLUDE_PATH="${webp_include_dir[0]}" \
        -DENABLE_PNG=1 -DENABLE_FREETYPE=1 -DENABLE_JPEG=1 -DENABLE_WEBP=1 \
        -DENABLE_TIFF=1 -DENABLE_GD_FORMATS=1 \
        -DBUILD_TEST=1 -B ./build

    cd build || exit

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
