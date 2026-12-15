#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="fmt"

uny_bdeps=("glibc" "linux-api-headers" "cmake" "ninja" "python")

pkg_build() {
    mkdir build
    cd build || exit

    cmake -D CMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -D CMAKE_INSTALL_LIBDIR=/uny/pkg/"$pkgname"/"$pkgver"/lib \
        -D BUILD_SHARED_LIBS=ON \
        -D FMT_TEST=OFF \
        -G Ninja ..

    ninja
    ninja install

    ####################################################
}
