#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="openssl"

uny_bdeps=("glibc" "linux-api-headers" "zlib")

pkg_build() {
    ./config --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
             --openssldir=/etc/ssl \
             --libdir=lib \
             shared                \
             zlib-dynamic

    make -j"$(nproc)"
    HARNESS_JOBS=$(nproc) make test

    sed -i '/INSTALL_LIBS/s/libcrypto.a libssl.a//' Makefile
    make install

    ####################################################
}
