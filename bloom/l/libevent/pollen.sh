#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libevent"

pkggit="https://github.com/libevent/libevent.git refs/tags/release-*-stable"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "release-[0-9.].*" | sed -e "s|release-||" -e "s|-stable||" -e "s|-|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}
