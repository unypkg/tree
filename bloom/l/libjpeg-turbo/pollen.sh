#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libjpeg-turbo"

pkggit="https://github.com/libjpeg-turbo/libjpeg-turbo.git refs/tags/*"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.].*" | sed "s|/||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    #cd libjpeg-turbo || exit
    #cd /uny/sources || exit

    version_details
    archiving_source
}
