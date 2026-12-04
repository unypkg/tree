#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libbpf"
pkggit="https://github.com/libbpf/libbpf.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_build() {
    unset LD_RUN_PATH

    cd src || exit

    DESTDIR=/uny/pkg/"$pkgname"/"$pkgver" make -j"$(nproc)" install 

    ####################################################
}
