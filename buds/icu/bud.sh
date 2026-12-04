#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="icu"
pkggit="https://github.com/unicode-org/icu.git refs/tags/release-*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/release-[0-9-]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "release-[0-9-].*" | sed -e "s|release-||" -e "s|-|.|")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    cd icu4c/source || exit

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
