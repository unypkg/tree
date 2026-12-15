#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="bzip2"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    # shellcheck disable=SC2016
    sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile
    sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile

    make CC="gcc $LDFLAGS" CFLAGS="$ldflags -fpic -fPIC -Wall -Winline -O2 -g -D_FILE_OFFSET_BITS=64" -f Makefile-libbz2_so
    make clean

    make CC="gcc $LDFLAGS" CFLAGS="$ldflags -Wall -Winline -O2 -g -D_FILE_OFFSET_BITS=64" -j"$(nproc)"
    make PREFIX=/uny/pkg/"$pkgname"/"$pkgver" install

    cp -av libbz2.so.* /uny/pkg/"$pkgname"/"$pkgver"/lib
    ln -sfv libbz2.so.1.0.8 /uny/pkg/"$pkgname"/"$pkgver"/lib/libbz2.so

    cp -v bzip2-shared /uny/pkg/"$pkgname"/"$pkgver"/bin/bzip2
    for i in bzcat bunzip2; do
        ln -sfv bzip2 /uny/pkg/"$pkgname"/"$pkgver"/bin/"$i"
    done

    ####################################################
}
