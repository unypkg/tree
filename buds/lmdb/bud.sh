#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="lmdb"
pkggit="https://git.openldap.org/openldap/openldap.git refs/tags/LMDB_*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "LMDB_[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "LMDB_[0-9.].*" | sed "s|LMDB_||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo
    mv -v openldap/libraries/liblmdb/* openldap/
    rm -rf openldap/libraries

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    XCFLAGS=-fPIC make -j"$(nproc)"
    make -j"$(nproc)" test
    make prefix=/uny/pkg/"$pkgname"/"$pkgver" install

    ####################################################
}
