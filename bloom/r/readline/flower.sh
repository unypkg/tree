#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="readline"

uny_bdeps=("glibc" "linux-api-headers" "ncurses")

pkg_build() {
    unset LD_RUN_PATH

    if compgen -G "../readline-*.patch" >/dev/null; then
        patch -Np1 -i ../readline-*.patch
    fi

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --with-curses \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/readline

    make SHLIB_LIBS="-lncursesw" -j"$(nproc)"
    make SHLIB_LIBS="-lncursesw" install

    ####################################################
}
