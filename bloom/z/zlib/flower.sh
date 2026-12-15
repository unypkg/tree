#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="zlib"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
    fi
    make install

    rm -fv /uny/pkg/"$pkgname"/"$pkgver"/lib/libz.a

    ####################################################
}
