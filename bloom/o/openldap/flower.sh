#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="openldap"

uny_bdeps=("glibc" "linux-api-headers" "groff")

pkg_build() {
    autoconf

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/uny/etc \
        --enable-dynamic \
        --disable-debug \
        --disable-slapd

    make -j"$(nproc)" depend
    make -j"$(nproc)" SOELIM=cat
    make -j"$(nproc)" SOELIM=cat install

    ####################################################
}
