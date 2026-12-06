#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="procps"
pkggit="https://gitlab.com/procps-ng/procps.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "ncurses")

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/procps-ng \
        --disable-static

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" -k check
    fi
    make -j"$(nproc)" install

    ####################################################
}
