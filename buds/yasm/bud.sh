#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="yasm"
pkggit="https://github.com/yasm/yasm.git refs/tags/v*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "python")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkgname" || exit
    wget https://github.com/yasm/yasm/pull/178.patch
    patch -i 178.patch
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh

    sed -i 's#) ytasm.*#)#' Makefile.in

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
