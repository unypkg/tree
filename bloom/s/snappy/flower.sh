#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="snappy"

uny_bdeps=("glibc" "linux-api-headers" "cmake")

pkg_build() {
    export CFLAGS="-O2 -fPIC"
    export CXXFLAGS="${CFLAGS}"

    mkdir build
    cd build || exit

    cmake -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -DCMAKE_INSTALL_LIBDIR=/uny/pkg/"$pkgname"/"$pkgver"/lib ..

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
