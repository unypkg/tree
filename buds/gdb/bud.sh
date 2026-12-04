#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="gdb"
pkggit="https://sourceware.org/git/binutils-gdb.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "python" "expat" "openssl")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "gdb-[0-9.]+-release$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "gdb-[0-9.].*" | sed -e "s|gdb-||" -e "s|-release||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit
    ./configure --disable-binutils --disable-ld --disable-gold --disable-gas --disable-sim --disable-gprof --disable-gprofng --disable-intl
    rm -rf binutils ld gold gas sim gprof gprofng
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    mkdir build
    cd build || exit

    python3_bin=(/uny/pkg/python/*/bin/python3)

    ../configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-system-readline \
        --with-python="${python3_bin[0]}" \
        --without-auto-load-safe-path \
        --disable-binutils --disable-ld --disable-gold --disable-gas --disable-sim --disable-gprof --disable-gprofng --disable-intl

    make -j"$(nproc)"

    make -j"$(nproc)" -C gdb install
    make -j"$(nproc)" -C gdbserver install

    ####################################################
}
