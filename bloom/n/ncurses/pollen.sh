#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="ncurses"

pkggit="https://github.com/ThomasDickey/ncurses-snapshots.git refs/tags/*"

gitdepth="--depth=1"

pkg_fetch() {
    local latest_head
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "refs/tags/v[0-9]+_[0-9]+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed -e "s|v||" -e "s|_|.|")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    repo_clone_version_archive
}
