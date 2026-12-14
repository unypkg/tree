#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libbpf"
pkggit="https://github.com/libbpf/libbpf.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "elfutils" "zlib")

pkg_build() {
    cd src || exit

    DESTDIR=/uny/pkg/"$pkgname"/"$pkgver" make -j"$(nproc)" install 

    ####################################################
}
