#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="sqlite"

uny_bdeps=("glibc" "linux-api-headers" "zlib")

pkg_build() {
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --enable-all \
        CPPFLAGS="$CPPFLAGS \
        -D SQLITE_ENABLE_COLUMN_METADATA=1 \
        -D SQLITE_ENABLE_UNLOCK_NOTIFY=1 \
        -D SQLITE_ENABLE_DBSTAT_VTAB=1 \
        -D SQLITE_SECURE_DELETE=1" &&
    make -j"$(nproc)"

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --enable-all
    make -j"$(nproc)" install

    ####################################################
}
