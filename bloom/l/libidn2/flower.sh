#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libidn2"

uny_bdeps=("glibc" "linux-api-headers" "libunistring" "gperf")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
                --disable-static

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
