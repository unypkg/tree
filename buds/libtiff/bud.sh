#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libtiff"
pkggit="https://gitlab.com/libtiff/libtiff.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "cmake" "ninja" "libjpeg-turbo")

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh

    mkdir -p libtiff-build
    cd libtiff-build || exit

    cmake -DCMAKE_INSTALL_DOCDIR=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/libtiff \
        -DCMAKE_INSTALL_LIBDIR=/uny/pkg/"$pkgname"/"$pkgver"/lib \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -G Ninja ..

    ninja
    ninja install

    ####################################################
}
