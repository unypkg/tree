#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libevent"

uny_bdeps=("glibc" "linux-api-headers" "cmake" "openssl")

pkg_build() {
    mkdir build
    cd build || exit

    cmake -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" ..

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" verify
    fi
    make -j"$(nproc)" install

    ####################################################
}
