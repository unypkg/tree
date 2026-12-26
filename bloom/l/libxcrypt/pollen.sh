#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libxcrypt"

pkggit="https://github.com/besser82/libxcrypt.git refs/tags/v*"

gitdepth="--depth=1"

pkg_fetch() {
    local latest_head
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "refs/tags/v[0-9]+\.[0-9]+\.[0-9]+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    curl -fsSL "https://github.com/besser82/libxcrypt/releases/download/v${latest_ver}/libxcrypt-${latest_ver}.tar.xz" \
        -o "libxcrypt-${latest_ver}.tar.xz"
}
