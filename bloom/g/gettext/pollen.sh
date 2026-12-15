#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gettext"

uny_mirror_repo="gettext"
uny_mirror_upstream="https://git.savannah.gnu.org/git/gettext.git"

pkggit="https://https.git.savannah.gnu.org/git/gettext.git refs/tags/v[0-9.]*"

gitdepth="--depth=1"

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    curl -fsSLO https://ftp.gnu.org/gnu/gettext/gettext-"$latest_ver".tar.xz
    version_details
}
