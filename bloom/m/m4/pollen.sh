#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="m4"

uny_mirror_repo="m4"
uny_mirror_upstream="https://git.savannah.gnu.org/git/m4.git"

pkggit="https://https.git.savannah.gnu.org/git/m4.git refs/tags/v1.4*"

gitdepth="--depth=1"

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --sort="v:refname" $pkggit | grep -E "v1\.4\.[0-9]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    curl -fsSLO https://ftp.gnu.org/gnu/m4/m4-"$latest_ver".tar.xz
    version_details
}
