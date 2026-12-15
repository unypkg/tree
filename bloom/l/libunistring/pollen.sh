#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libunistring"

uny_mirror_repo="libunistring"
uny_mirror_upstream="https://git.savannah.gnu.org/git/libunistring.git"

pkggit="https://git.savannah.gnu.org/git/libunistring.git refs/tags/*"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkgname" || exit
    ./autopull.sh
    ./autogen.sh
    cd /uny/sources || exit

    version_details
    archiving_source
}
