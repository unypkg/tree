#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="expat"
pkggit="https://github.com/libexpat/libexpat.git refs/tags/R_[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "R_[0-9](_[0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed -e "s|R_||" -e "s|_|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit
    mv expat ../expat
    cd /uny/sources || exit
    rm -r "$pkg_git_repo_dir"
    cd expat || exit
    ./buildconf.sh
    cd /uny/sources || exit
    pkg_git_repo_dir=expat
    archiving_source
}

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/"$pkgname"

    make -j"$(nproc)"
    make -j"$(nproc)" check
    make install

    ####################################################
}
