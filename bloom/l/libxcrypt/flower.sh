#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libxcrypt"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    unset LD_RUN_PATH

    if [[ -f lib/crypt-sm3-yescrypt.c ]]; then
        sed -i '/strchr/s/const//' lib/crypt-{sm3,gost}-yescrypt.c
    fi

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-hashes=strong,glibc \
        --enable-obsolete-api=no \
        --disable-static \
        --disable-failure-tokens

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" check
    fi
    make install

    ####################################################
}
