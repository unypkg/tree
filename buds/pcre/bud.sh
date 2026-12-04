#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="pcre"
tag_filter="v[0-9.]+$"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_build() {
    unset LD_RUN_PATH

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-jit --enable-unicode-properties --enable-utf \
        --with-pic --with-match-limit=100000

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
