#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gmp"

gitdepth="--depth=1"

pkg_fetch() {
    latest_pkg="$(curl -L https://ftp.gnu.org/gnu/gmp/ | tac | tac | grep -oE "gmp-.*.tar.xz\"" | sed "s|\"||" | sort --version-sort | tail -n 1)"
    latest_ver="$(echo "$latest_pkg" | cut --delimiter='-' --fields=2 | sed "s|.tar.xz||")"
    latest_commit_id="$latest_ver"
    wget https://ftp.gnu.org/gnu/gmp/"$latest_pkg"
    version_details
}
