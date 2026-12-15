#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="texinfo"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "ncurses" "perl" "gettext")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
    fi
    make install
    make TEXMF=/uny/pkg/"$pkgname"/"$pkgver"/share/texmf install-tex

    ####################################################
}
