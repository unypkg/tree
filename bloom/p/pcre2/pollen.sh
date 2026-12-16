#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="pcre2"

pkggit="https://github.com/PCRE2Project/pcre2.git refs/tags/pcre2-*"

gitdepth="--depth=1"

uny_fetch_deps=("perl" "m4" "autoconf" "automake" "libtool")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "pcre2-[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "pcre2-[0-9.]*" | sed "s|pcre2-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit 1
    ./autogen.sh || exit 1
    cd /uny/sources || exit 1
    archiving_source
}
