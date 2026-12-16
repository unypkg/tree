#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="mpfr"

pkggit="https://gitlab.inria.fr/mpfr/mpfr.git refs/tags/[0-9.]*"

gitdepth="--depth=1"

uny_fetch_deps=("perl" "m4" "autoconf" "automake" "libtool")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "refs/tags/[0-9]+(\.[0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3)"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    git_clone_source_repo
    cd "$pkg_git_repo_dir" || exit 1
    autoreconf -fi || exit 1
    cd /uny/sources || exit 1
    archiving_source
}
