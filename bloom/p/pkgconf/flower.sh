#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="pkgconf"

uny_bdeps=("glibc" "linux-api-headers" "gcc")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/pkgconf

    make -j"$(nproc)"
    make install

    ln -sfv pkgconf /uny/pkg/"$pkgname"/"$pkgver"/bin/pkg-config
    ln -sfv pkgconf.1 /uny/pkg/"$pkgname"/"$pkgver"/share/man/man1/pkg-config.1

    ####################################################
}
