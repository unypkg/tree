#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dejagnu"

uny_bdeps=("glibc" "linux-api-headers" "tcl" "expect")

pkg_build() {
    mkdir -v build
    cd build || exit

    ../configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)" install
    if makeinfo --version >/dev/null 2>&1; then
        makeinfo --html --no-split -o doc/dejagnu.html ../doc/dejagnu.texi
        makeinfo --plaintext -o doc/dejagnu.txt ../doc/dejagnu.texi
        install -v -dm755 /uny/pkg/"$pkgname"/"$pkgver"/share/doc/dejagnu
        install -v -m644 doc/dejagnu.{html,txt} /uny/pkg/"$pkgname"/"$pkgver"/share/doc/dejagnu
    fi

    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" check
    fi

    manual_deps=("tcl" "expect")

    ####################################################
}
