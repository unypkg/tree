#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="fontconfig"

pkggit="https://gitlab.freedesktop.org/fontconfig/fontconfig.git refs/tags/*"

tag_filter="refs/tags/[0-9]+\.[0-9]+(\.[0-9]+)*$"

gitdepth="--depth=1"

pkg_prepare_source() {
    mkdir -p "${pkg_git_repo_dir:-$pkgname}/_wheels"
    python3 -m pip download meson -d "${pkg_git_repo_dir:-$pkgname}/_wheels" || exit 1
}
