#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="flex"

uny_bdeps=("glibc" "linux-api-headers" "m4")

pkg_build() {
    sed -i "/math.h/a #include <malloc.h>" src/flexdef.h

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/flex \
        --disable-static

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make check -j"$(nproc)"
    fi
    make install

    ln -sv flex /uny/pkg/"$pkgname"/"$pkgver"/bin/lex

    ####################################################
}
