#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="rclone"

pkggit="https://github.com/rclone/rclone.git refs/tags/*"

gitdepth="--depth=1"

uny_fetch_deps=("go")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit
    GOPATH="${GOPATH:-/tmp/uny-gopath}" go mod vendor
    cd /uny/sources || exit
    archiving_source
}
