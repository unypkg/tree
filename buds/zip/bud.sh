#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="zip"
pkggit=""
gitdepth=""

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    latest_head="no-head"
    latest_ver="3.0"
    latest_commit_id="no-commit"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    wget https://sourceforge.net/projects/infozip/files/Zip%203.x%20%28latest%29/3.0/zip30.tar.gz
    tar xf zip30.tar.gz
    rm -f zip30.tar.gz
    mv zip30 zip

    #cd "$pkg_git_repo_dir" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    make -j"$(nproc)" -f unix/Makefile generic CC="gcc -std=gnu89"

    make -j"$(nproc)" prefix=/uny/pkg/"$pkgname"/"$pkgver" -f unix/Makefile install

    ####################################################
}
