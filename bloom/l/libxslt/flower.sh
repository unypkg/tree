#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libxslt"

uny_bdeps=("glibc" "linux-api-headers" "python" "expat" "libxml2")

pkg_build() {
    ./autogen.sh --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static                       \
        --docdir=/usr/share/doc/libxslt

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
