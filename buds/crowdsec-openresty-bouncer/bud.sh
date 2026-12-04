#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="crowdsec-openresty-bouncer"
pkggit="https://github.com/crowdsecurity/cs-openresty-bouncer.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit
    git clone https://github.com/crowdsecurity/lua-cs-bouncer.git
    sed '/git clone -b .*/d' -i Makefile
    cd /uny/sources || exit

    keep_git_dir=yes
    archiving_source
}

pkg_build() {
    #unset LD_RUN_PATH

    make BUILD_VERSION=v"$pkgver" release

    tar xzvf "$pkgname".tgz
    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"
    cp -a "$pkgname"-v*/* /uny/pkg/"$pkgname"/"$pkgver"/

    ####################################################
}
