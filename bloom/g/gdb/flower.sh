#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gdb"

uny_bdeps=("glibc" "linux-api-headers" "python" "expat" "openssl" "gmp" "mpfr" "ncurses" "readline")

pkg_build() {
    mkdir build
    cd build || exit

    local python3_dir ncurses_dir
    python3_dir="$(uny_latest_pkg_dir python)"
    ncurses_dir="$(uny_latest_pkg_dir ncurses)"

    CPPFLAGS="${CPPFLAGS:-} -I${ncurses_dir}/include/ncursesw -I${ncurses_dir}/include" \
    CFLAGS="${CFLAGS:-} -O2 -I${ncurses_dir}/include/ncursesw" \
    CXXFLAGS="${CXXFLAGS:-} -O2 -I${ncurses_dir}/include/ncursesw" \
    MAKEINFO=true \
    ../configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-system-readline \
        --with-python="${python3_dir}/bin/python3" \
        --without-auto-load-safe-path \
        --disable-binutils --disable-ld --disable-gold --disable-gas --disable-sim --disable-gprof --disable-gprofng --disable-intl --disable-nls

    make -j"$(nproc)" MAKEINFO=true

    make -j"$(nproc)" MAKEINFO=true -C gdb install
    make -j"$(nproc)" MAKEINFO=true -C gdbserver install

    ####################################################
}
