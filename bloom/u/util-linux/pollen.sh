#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="util-linux"

pkggit="https://github.com/util-linux/util-linux.git refs/tags/v[0-9.]*"

gitdepth="--depth=1"

uny_fetch_deps=("perl" "m4" "autoconf" "automake" "libtool" "gettext" "pkgconf")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit 1
    ./autogen.sh || exit 1
    cd /uny/sources || exit 1
    archiving_source
}
