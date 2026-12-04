#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="go"
pkggit="https://github.com/golang/go.git refs/tags/go*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "go[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "go[0-9.].*" | sed "s|go||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    wget -O- https://go.dev/dl/go"$latest_ver".linux-amd64.tar.gz | tar xfz -

    #git_clone_source_repo
    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    cd /sources || exit
    mkdir -pv /uny/pkg/"$pkgname"
    mv go-"$pkgver" /uny/pkg/"$pkgname"/"$pkgver" 

    ####################################################
}
