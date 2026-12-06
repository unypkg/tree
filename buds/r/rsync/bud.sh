#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="rsync"
pkggit="https://github.com/rsyncproject/rsync.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "openssl")

pkg_build() {
    unset LD_RUN_PATH

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc/uny/rsync \
        --disable-lz4 \
        --disable-xxhash \
        --without-included-zlib \
        --disable-idn \
        --disable-md2man

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
