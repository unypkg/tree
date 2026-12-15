#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="python"

pkggit="https://github.com/python/cpython.git refs/tags/v[0-9.]*"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9](.[0-9]+)[^a-z]+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    ### Check if the build should be continued
    version_details


    git_clone_source_repo
    archiving_source
}
