#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="liburing"
pkggit="https://github.com/axboe/liburing.git refs/tags/*"
tag_filter="liburing-[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    unset LD_RUN_PATH

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check || true
    fi
    make -j"$(nproc)" install

    #mv /uny/pkg/"$pkgname"/"$pkgver"/include/liburing/* /uny/pkg/"$pkgname"/"$pkgver"/include
    #rm -rf /uny/pkg/"$pkgname"/"$pkgver"/include/liburing

    ####################################################
}
