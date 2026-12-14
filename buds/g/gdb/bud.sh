#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="gdb"
pkggit="https://sourceware.org/git/binutils-gdb.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "python" "expat" "openssl" "gmp" "mpfr" "ncurses" "readline")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "gdb-[0-9.]+-release$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "gdb-[0-9.].*" | sed -e "s|gdb-||" -e "s|-release||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit
    rm -rf binutils ld gold gas sim gprof gprofng
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    mkdir build
    cd build || exit

    local python3_dir ncurses_dir
    python3_dir="$(uny_latest_pkg_dir python)"
    ncurses_dir="$(uny_latest_pkg_dir ncurses)"

    CPPFLAGS="${CPPFLAGS:-} -I${ncurses_dir}/include/ncursesw -I${ncurses_dir}/include" \
    CFLAGS="${CFLAGS:-} -O2 -I${ncurses_dir}/include/ncursesw" \
    CXXFLAGS="${CXXFLAGS:-} -O2 -I${ncurses_dir}/include/ncursesw" \
    ../configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-system-readline \
        --with-python="${python3_dir}/bin/python3" \
        --without-auto-load-safe-path \
        --disable-binutils --disable-ld --disable-gold --disable-gas --disable-sim --disable-gprof --disable-gprofng --disable-intl

    make -j"$(nproc)"

    make -j"$(nproc)" -C gdb install
    make -j"$(nproc)" -C gdbserver install

    ####################################################
}
