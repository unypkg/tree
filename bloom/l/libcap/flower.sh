#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libcap"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    unset LD_RUN_PATH

    sed -i '/install -m.*STA/d' libcap/Makefile

    make prefix=/uny/pkg/"$pkgname"/"$pkgver" lib=lib -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" test
    fi

    make prefix=/uny/pkg/"$pkgname"/"$pkgver" lib=lib install

    ####################################################
}
