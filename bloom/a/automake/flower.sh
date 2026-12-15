#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="automake"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "m4" "perl" "autoconf")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/automake

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j$(($(nproc) > 4 ? $(nproc) : 4)) check
    fi
    make install

    # Link libtool m4 files
    mkdir -p "/uny/pkg/automake/${pkgver}/share/aclocal"
    echo "/uny/pkg/*/*/share/aclocal" >"/uny/pkg/automake/${pkgver}/share/aclocal/dirlist"

    ####################################################
}
