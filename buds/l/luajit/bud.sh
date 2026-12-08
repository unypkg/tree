#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="luajit"
pkggit="https://github.com/LuaJIT/LuaJIT.git refs/heads/v2.1"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --heads $pkggit | tail --lines=1)"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    latest_ver="2.1.$(echo "$latest_commit_id" | cut -c1-8)"
    version_details
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    make -j"$(nproc)" PREFIX=/uny/pkg/"$pkgname"/"$pkgver"
    make install PREFIX=/uny/pkg/"$pkgname"/"$pkgver"
}
