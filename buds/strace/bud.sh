#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="strace"
pkggit="https://github.com/strace/strace.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    unset LD_RUN_PATH

    ./bootstrap

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" -k check
    fi
    make -j"$(nproc)" install

    ####################################################
}
