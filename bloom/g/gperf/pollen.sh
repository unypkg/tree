#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gperf"

uny_mirror_repo="gperf"
uny_mirror_upstream="https://git.savannah.gnu.org/git/gperf.git"

pkggit="https://git.savannah.gnu.org/git/gperf.git refs/tags/*"

gitdepth="--depth=1"

uny_fetch_deps=("perl" "m4" "autoconf" "automake" "libtool" "gettext")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkgname" || exit
    ./autopull.sh || exit 1
    ./autogen.sh || exit 1
    cd /uny/sources || exit

    version_details
    archiving_source
}
