#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="boringssl"

uny_bdeps=("glibc" "linux-api-headers" "cmake" "ninja")

pkg_build() {
    mkdir build
    cd build || exit

    cmake .. -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=1 \
        -DCMAKE_INSTALL_LIBDIR=/uny/pkg/"$pkgname"/"$pkgver"/lib \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -G Ninja ..

    ninja
    ninja install

    ####################################################
}
