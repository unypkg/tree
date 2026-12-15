#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libzip"

uny_bdeps=("glibc" "linux-api-headers" "cmake" "openssl" "zlib")

pkg_build() {
    mkdir build
    cd build || exit

    cmake \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -DCMAKE_INSTALL_LIBDIR=lib ..

    make -j"$(nproc)"
    make -j"$(nproc)" test
    make -j"$(nproc)" install

    ####################################################
}
