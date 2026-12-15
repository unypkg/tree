#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="mpc"

uny_bdeps=("glibc" "linux-api-headers" "gmp" "mpfr")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/mpc

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" html
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
        make install-html
    fi

    make install

    ####################################################
}
