#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="fontconfig"
pkggit="https://gitlab.freedesktop.org/fontconfig/fontconfig.git refs/tags/*"
tag_filter="refs/tags/[0-9]+\.[0-9]+(\.[0-9]+)*$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "freetype" "expat" "pkgconf" "perl" "autoconf" "automake" "libtool" "gettext" "gperf" "python")

pkg_build() {
    rm -f /uny/build/"$pkgname"/deps/lib/*.la /uny/pkg/*/*/lib/*.la
    ./autogen.sh \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
