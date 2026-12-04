#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="openssl"
pkggit="https://github.com/openssl/openssl.git refs/tags/openssl-*"
tag_filter="openssl-[0-9.]*$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths_temp")

pkg_build() {
    unset LD_RUN_PATH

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
