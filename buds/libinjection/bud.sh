#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libinjection"
pkggit="https://github.com/client9/libinjection.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "python")

pkg_build() {
    unset LD_RUN_PATH

    cd src || exit
    sed "s|PREFIX=.*|PREFIX=/uny/pkg/$pkgname/$pkgver|" -i Makefile

    make -j"$(nproc)"
    make -j"$(nproc)" check
    ranlib libinjection.a
    make -j"$(nproc)" install
    cp -a libinjection.so "/uny/pkg/$pkgname/$pkgver/lib"

    ####################################################
}
