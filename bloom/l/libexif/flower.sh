#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libexif"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    autoreconf -i

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --with-doc-dir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/libexif

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
