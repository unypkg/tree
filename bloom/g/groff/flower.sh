#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="groff"

uny_bdeps=("glibc" "linux-api-headers" "netpbm")

pkg_build() {
    mkdir -p doc
    [[ -f doc/gnu.png ]] || touch doc/gnu.png
    [[ -f doc/line-layout.png ]] || touch doc/line-layout.png
    [[ -f doc/gnu.eps ]] || printf '%%!PS-Adobe-3.0 EPSF-3.0\n%%%%BoundingBox: 0 0 1 1\n%%%%EOF\n' >doc/gnu.eps
    MAKEINFO=true PAGE=A4 ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-doc=no

    make -j"$(nproc)" MAKEINFO=true
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install MAKEINFO=true

    ####################################################
}
