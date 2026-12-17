#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="systemd"

pkggit="https://github.com/systemd/systemd.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"

uny_fetch_deps=("python")

pkg_prepare_source() {
    mkdir -p "${pkg_git_repo_dir:-$pkgname}/_wheels"
    python3 -m pip download meson jinja2 -d "${pkg_git_repo_dir:-$pkgname}/_wheels" || exit 1
}
