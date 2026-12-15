#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libjpeg-turbo"

uny_bdeps=("glibc" "linux-api-headers" "cmake" "yasm")

pkg_build() {
    mkdir build
    cd build || exit

    cmake -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -DCMAKE_BUILD_TYPE=RELEASE \
        -DENABLE_STATIC=FALSE \
        -DCMAKE_INSTALL_DEFAULT_LIBDIR=lib \
        -DCMAKE_INSTALL_DOCDIR=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/libjpeg-turbo \
        ..

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
