#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="tcl"

pkggit="https://github.com/tcltk/tcl.git refs/tags/core-[0-9.]*"

gitdepth="--depth=1"

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "core-[0-9](-[0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed -e "s|core-||" -e "s|-|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    git_clone_source_repo
    archiving_source
}
