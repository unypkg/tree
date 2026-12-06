#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="pcre2"
pkggit="https://github.com/PCRE2Project/pcre2.git refs/tags/pcre2-*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "zlib" "bzip2" "readline")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "pcre2-[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "pcre2-[0-9.]*" | sed "s|pcre2-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd pcre2 || exit
    ./autogen.sh
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/pcre2 \
        --enable-unicode \
        --enable-jit \
        --enable-pcre2-16 \
        --enable-pcre2-32 \
        --enable-pcre2grep-libz \
        --enable-pcre2grep-libbz2 \
        --enable-pcre2test-libreadline \
        --disable-static

    make -j"$(nproc)"
    make -j"$(nproc)" check
    make install

    ####################################################
}
