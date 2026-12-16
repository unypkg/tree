#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="curl"

uny_bdeps=("glibc" "linux-api-headers" "autoconf" "automake" "libtool" "libpsl" "libidn2" "libunistring" "nghttp2" "openssl" "zlib" "zstd")

pkg_build() {
    find /uny/pkg/*/*/lib -maxdepth 1 -name '*.la' -delete 2>/dev/null || true
    autoreconf -fi

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static                        \
        --with-openssl                          \
        --with-libidn2                          \
        --enable-threaded-resolver              \
        --with-ca-bundle=/etc/ssl/certs/ca-certificates.crt \
        --with-ca-path=/etc/ssl/certs

    make -j"$(nproc)"

    make -j"$(nproc)" install

    rm -rf docs/examples/.deps &&
    find docs \( -name Makefile\* -o  \
                 -name \*.1       -o  \
                 -name \*.3       -o  \
                 -name CMakeLists.txt \) -delete &&
    mkdir -p /uny/pkg/"$pkgname"/"$pkgver"/share/doc
    cp -v -R docs -T /uny/pkg/"$pkgname"/"$pkgver"/share/doc/curl

    ####################################################
}
