#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="fontconfig"

uny_bdeps=("glibc" "linux-api-headers" "freetype" "expat" "zlib" "pkgconf" "gettext" "gperf" "python" "meson" "ninja")

pkg_build() {
    meson setup build \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --buildtype=release \
        -Ddoc=disabled \
        -Dtests=disabled

    ninja -C build -j"$(nproc)"
    ninja -C build install
}
