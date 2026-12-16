#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dos2unix"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    cat Makefile | sed "s|prefix.*=.*/usr|prefix=|g" -i Makefile

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"
    make DESTDIR=/uny/pkg/"$pkgname"/"$pkgver" install

    ####################################################
}
