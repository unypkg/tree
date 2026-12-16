#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="mpfr"

uny_bdeps=("glibc" "linux-api-headers" "gmp")

pkg_build() {
    sed -e 's/+01,234,567/+1,234,567 /' \
        -e 's/13.10Pd/13Pd/' \
        -i tests/tsprintf.c

    ./configure MAKEINFO=true \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --enable-thread-safe \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/mpfr

    make -j"$(nproc)" MAKEINFO=true
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" MAKEINFO=true html
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
        make install-html
    fi

    make install

    ####################################################
}
