#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libbcrypt"
pkggit="https://github.com/litespeedtech/libbcrypt.git refs/heads/master"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --sort="v:refname" $pkggit)"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    local commit_count
    commit_count="$(uny_git_commit_count "https://github.com/litespeedtech/libbcrypt.git" "master")"
    latest_ver="${commit_count}.${latest_commit_id:0:8}"

    version_details


    git_clone_source_repo

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    make -j"$(nproc)"

    mkdir -p /uny/pkg/"$pkgname"/"$pkgver"/{lib,include}

    cp bcrypt.h /uny/pkg/"$pkgname"/"$pkgver"/include
    cp bcrypt.a /uny/pkg/"$pkgname"/"$pkgver"/lib/libbcrypt.a

    ####################################################
}
