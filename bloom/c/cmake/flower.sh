#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="cmake"

uny_bdeps=("glibc" "linux-api-headers" "expat" "curl" "libarchive" "libuv" "libxml2" "zlib" "bzip2" "xz" "zstd" "nghttp2" "openssl" "libpsl" "libidn2" "libunistring")

pkg_build() {
    ./bootstrap --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --parallel="$(nproc)" \
        --system-curl \
        --system-expat \
        --system-zlib \
        --system-bzip2 \
        --system-liblzma \
        --system-nghttp2 \
        --system-zstd \
        --system-libarchive \
        --system-libuv \
        --bootstrap-system-libuv \
        --verbose

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
