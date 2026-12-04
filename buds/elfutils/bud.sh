#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="elfutils"
pkggit="https://sourceware.org/git/elfutils.git refs/tags/*"
tag_filter="elfutils-[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "curl" "libarchive")

pkg_build() {
    unset LD_RUN_PATH

    autoreconf -i -f

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-maintainer-mode \
        --disable-debuginfod \
        --program-prefix="eu-"

    make -j"$(nproc)"
    make -j"$(nproc)" check
    make -j"$(nproc)" install

    ####################################################
}
