#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libxslt"
pkggit="https://gitlab.gnome.org/GNOME/libxslt.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "python" "expat" "libxml2")

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static                       \
        --docdir=/usr/share/doc/libxslt

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
