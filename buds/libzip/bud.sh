#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libzip"
pkggit="https://github.com/nih-at/libzip.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "cmake" "openssl")

pkg_build() {
    unset LD_RUN_PATH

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
