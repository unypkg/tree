#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libtool"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "m4")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" -k check
    fi
    make install

    rm -fv /uny/pkg/"$pkgname"/"$pkgver"/lib/libltdl.a

    ####################################################
}
