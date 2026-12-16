#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gperf"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    sed -i 's/gperf\.pdf//g' doc/Makefile.in
    touch doc/gperf.info

    ./configure MAKEINFO=true \
                --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
                --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/gperf

    make -j"$(nproc)" MAKEINFO=true
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j1 check
    fi
    make -j"$(nproc)" MAKEINFO=true install

    ####################################################
}
