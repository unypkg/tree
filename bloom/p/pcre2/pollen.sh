#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="pcre2"

pkggit="https://github.com/PCRE2Project/pcre2.git refs/tags/pcre2-*"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "pcre2-[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "pcre2-[0-9.]*" | sed "s|pcre2-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd pcre2 || exit
    ./autogen.sh
    cd /uny/sources || exit
    archiving_source
}
