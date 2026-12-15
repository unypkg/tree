#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libtool"

uny_mirror_repo="libtool"
uny_mirror_upstream="https://git.savannah.gnu.org/git/libtool.git"

gitdepth="--depth=1"

pkg_fetch() {
    libtool_stable_ver="$(
    curl -L https://ftp.gnu.org/gnu/libtool/ | tac | tac | grep -oE "libtool-.*.tar.xz\"" |
    sed -e "s|.tar.xz\"||" -e "s|libtool-||" | sort --version-sort | tail -n 1
    )"
    pkggit="https://https.git.savannah.gnu.org/git/libtool.git refs/tags/v${libtool_stable_ver}*"
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    curl -fsSLO https://ftp.gnu.org/gnu/libtool/libtool-"$latest_ver".tar.xz
    version_details
}
