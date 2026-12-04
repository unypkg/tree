#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="freetype"
pkggit="https://gitlab.freedesktop.org/freetype/freetype.git refs/tags/VER-*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "libpng")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "VER-[0-9-]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "VER-[0-9-].*" | sed -e "s|VER-||" -e "s|-|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkgname" || exit
    sh autogen.sh
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-freetype-config \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
