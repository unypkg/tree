#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="automake"

uny_mirror_repo="automake"
uny_mirror_upstream="https://git.savannah.gnu.org/git/automake.git"

pkggit="https://https.git.savannah.gnu.org/git/automake.git refs/tags/v[0-9.]*"

gitdepth="--depth=1"

pkg_fetch() {
    # shellcheck disable=SC2086,SC2034
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit 2>/dev/null | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1 || true)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    if [[ -z "$latest_ver" ]]; then
        latest_ver="$(curl -fsSL https://ftp.gnu.org/gnu/automake/ | grep -oE 'automake-[0-9]+(\.[0-9]+)+\.tar\.xz' | sed -E 's/^automake-//; s/\.tar\.xz$//' | sort -V | tail -n 1)"
        latest_commit_id=""
    fi
    [[ -n "$latest_ver" ]] || { echo "ERROR: Could not resolve latest automake version." >&2; exit 1; }
    curl -fsSLO "https://ftp.gnu.org/gnu/automake/automake-${latest_ver}.tar.xz"
    version_details
}
