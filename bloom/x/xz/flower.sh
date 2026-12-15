#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="xz"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/xz

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make check -j"$(nproc)"
    fi
    make install

    ####################################################
}
