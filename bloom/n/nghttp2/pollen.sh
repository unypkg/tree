#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="nghttp2"

pkggit="https://github.com/nghttp2/nghttp2.git refs/tags/*"

gitdepth="--depth=1"

uny_fetch_deps=("perl" "m4" "autoconf" "automake" "libtool")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkgname" || exit
    git submodule update --init
    autoreconf -fi || exit 1
    cd /uny/sources || exit

    version_details
    archiving_source
}
