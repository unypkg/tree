#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="bzip2"

pkggit="https://gitlab.com/bzip2/bzip2.git refs/tags/bzip2-[0-9.]*"

gitdepth="--depth=1"

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "bzip2-[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|bzip2-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    git_clone_source_repo
    archiving_source
}
