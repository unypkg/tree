#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="less"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "ncurses")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" --sysconfdir=/etc

    make -j"$(nproc)"
    make -f Makefile.aut less.nro lesskey.nro lessecho.nro

    make install

    ####################################################
}
