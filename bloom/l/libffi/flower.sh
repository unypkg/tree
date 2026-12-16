#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libffi"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    ./configure MAKEINFO=true \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --with-gcc-arch=native

    make -j"$(nproc)"
    make -j"$(nproc)" check
    make install

    ####################################################
}
