#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libidn2"
pkggit="https://gitlab.com/libidn/libidn2.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "libunistring" "gperf")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkgname" || exit
    ./bootstrap --skip-po
    ./configure --enable-gcc-warnings=error --enable-valgrind-tests
    make -j"$(nproc)" V=1 -k check VERBOSE=t
    make -C doc compare-makefile
    make -j"$(nproc)" syntax-check
    make abi-check
    make dist

    cd /uny/sources || exit
    tar xf libidn2/libidn2-2.3.7.tar.gz
    rm -rf libidn2
    mv libidn2-2.3.7 libidn2

    version_details
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
                --disable-static

    make -j"$(nproc)"
    make -j"$(nproc)" check
    make -j"$(nproc)" install

    ####################################################
}
