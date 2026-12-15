#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gcc"

gitdepth="--depth=1"

pkg_fetch() {
    if [[ -n "${LFS_GCC_VER:-}" ]]; then
        gcc_major="${LFS_GCC_VER%%.*}"
        pkggit="https://gcc.gnu.org/git/gcc.git refs/tags/releases/gcc-${gcc_major}.*"
        # shellcheck disable=SC2086
        latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "releases/gcc-${gcc_major}\.[0-9]+\.[0-9]+$" | tail --lines=1)"
        if [[ -z "$latest_head" ]]; then
            pkggit="https://gcc.gnu.org/git/gcc.git refs/tags/releases/gcc-${LFS_GCC_VER}"
            # shellcheck disable=SC2086
            latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | tail --lines=1)"
        fi
    else
        pkggit="https://gcc.gnu.org/git/gcc.git refs/tags/releases/gcc-*"
        # shellcheck disable=SC2086
        latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "releases/gcc-[0-9]+\.[0-9]+\.[0-9]+$" | tail --lines=1)"
    fi
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=4 | sed "s|gcc-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    pkggit="https://gcc.gnu.org/git/gcc.git refs/tags/releases/gcc-${latest_ver}"
    version_details
    git_clone_source_repo
    archiving_source
}
