#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="dos2unix"
pkggit="https://git.code.sf.net/p/dos2unix/dos2unix refs/tags/dos2unix-*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths_temp")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "dos2unix-[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "dos2unix-[0-9.]*" | sed "s|dos2unix-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd dos2unix || exit
    make dist
    cd /uny/sources || exit
    rm -rvf d2u752 d2u752.zip dos2unix dos2unix-*.tar.gz
    mv -v dos2unix-* dos2unix
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    cat Makefile | sed "s|prefix.*=.*/usr|prefix=|g" -i Makefile

    make -j"$(nproc)"
    make -j"$(nproc)" check

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"
    make DESTDIR=/uny/pkg/"$pkgname"/"$pkgver" install

    ####################################################
}
