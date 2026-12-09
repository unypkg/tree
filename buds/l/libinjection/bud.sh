#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libinjection"
pkggit="https://github.com/libinjection/libinjection.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "python")

pkg_build() {
    cd src || exit
    sed "s|PREFIX=.*|PREFIX=/uny/pkg/$pkgname/$pkgver|" -i Makefile

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    ranlib libinjection.a
    make -j"$(nproc)" install
    mkdir -p "/uny/pkg/$pkgname/$pkgver/lib"
    cp -a libinjection.so "/uny/pkg/$pkgname/$pkgver/lib"

    ####################################################
}
