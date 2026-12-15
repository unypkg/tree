#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="curl"

pkggit="https://github.com/curl/curl.git"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/curl-[0-9_]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "curl-[0-9_].*" | sed -e "s|curl-||" -e "s|_|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    #cd "$pkgname" || exit
    #autoreconf -fi
    #cd /uny/sources || exit

    version_details
    archiving_source
}
