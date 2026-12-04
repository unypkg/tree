#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libexif"
pkggit="https://github.com/libexif/libexif.git refs/tags/libexif-*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "libexif-[0-9_]+-release$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "libexif-[0-9.].*" | sed -e "s|libexif-||" -e "s|-release||" -e "s|_|.|g")"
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

    autoreconf -i

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --with-doc-dir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/libexif

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
