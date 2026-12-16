#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libunistring"

uny_bdeps=("glibc" "linux-api-headers" "gperf")

pkg_build() {
    ./configure MAKEINFO=true \
                --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
                --disable-static \
                --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/libunistring

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
