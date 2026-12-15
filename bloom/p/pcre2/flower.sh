#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="pcre2"

uny_bdeps=("glibc" "linux-api-headers" "zlib" "bzip2" "readline")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/pcre2 \
        --enable-unicode \
        --enable-jit \
        --enable-pcre2-16 \
        --enable-pcre2-32 \
        --enable-pcre2grep-libz \
        --enable-pcre2grep-libbz2 \
        --enable-pcre2test-libreadline \
        --disable-static

    make -j"$(nproc)"
    make -j"$(nproc)" check
    make install

    ####################################################
}
