#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="bc"

uny_bdeps=("glibc" "linux-api-headers" "readline")

pkg_build() {
    CC='gcc -std=c99' ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" -G -O3 -r

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make test -j"$(nproc)"
    fi
    make install

    ####################################################
}
