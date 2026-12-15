#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gdb"

pkggit="https://sourceware.org/git/binutils-gdb.git refs/tags/*"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "gdb-[0-9.]+-release$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "gdb-[0-9.].*" | sed -e "s|gdb-||" -e "s|-release||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit
    rm -rf binutils ld gold gas sim gprof gprofng
    cd /uny/sources || exit
    archiving_source
}
