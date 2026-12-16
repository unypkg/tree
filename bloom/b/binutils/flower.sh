#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="binutils"

uny_bdeps=("glibc" "linux-api-headers" "zlib" "zstd")

pkg_build() {
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        expect -c "spawn ls" || exit 1
    fi

    mkdir -v build
    cd build || exit

    ../configure MAKEINFO=true \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc \
        --enable-gold \
        --enable-ld=default \
        --enable-plugins \
        --enable-shared \
        --disable-werror \
        --enable-64-bit-bfd \
        --disable-nls \
        --with-system-zlib

    make tooldir=/uny/pkg/"$pkgname"/"$pkgver" MAKEINFO=true -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -k -j"$(nproc)" check
    fi
    make tooldir=/uny/pkg/"$pkgname"/"$pkgver" MAKEINFO=true install

    rm -fv /uny/pkg/"$pkgname"/"$pkgver"/lib/lib{bfd,ctf,ctf-nobfd,sframe,opcodes}.a
    rm -fv /uny/pkg/"$pkgname"/"$pkgver"/share/man/man1/{gprofng,gp-*}.1

    ####################################################
}
