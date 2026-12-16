#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libpsl"

uny_bdeps=("glibc" "linux-api-headers" "python" "libidn2" "libunistring")

pkg_build() {
    autoreconf --install --force --symlink

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
