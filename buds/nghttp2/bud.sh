#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="nghttp2"
pkggit="https://github.com/nghttp2/nghttp2.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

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
    git submodule update --init
    autoreconf -i
    automake
    autoconf
    cd /uny/sources || exit

    version_details
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static  \
        --enable-lib-only \
        --docdir=/usr/share/doc/nghttp2

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
