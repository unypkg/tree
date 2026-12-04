#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="boost"
pkggit="https://github.com/boostorg/boost.git refs/tags/*"
tag_filter="boost-[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "icu" "python")

pkg_build() {
    unset LD_RUN_PATH

    ./bootstrap.sh --prefix=/uny/pkg/"$pkgname"/"$pkgver" --with-python=python3
    ./b2 stage -j"$(nproc)" threading=multi link=shared

    ./b2 install threading=multi link=shared

    ####################################################
}
