#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="bison"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "m4" "gettext" "ncurses")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/bison

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
    fi
    make install

    ####################################################
}
