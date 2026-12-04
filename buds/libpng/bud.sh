#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libpng"
pkggit="https://git.code.sf.net/p/libpng/code refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    #git_clone_source_repo

    wget https://downloads.sourceforge.net/libpng/libpng-"$latest_ver".tar.xz
    wget https://downloads.sourceforge.net/sourceforge/libpng-apng/libpng-"$latest_ver"-apng.patch.gz
    tar xf libpng-"$latest_ver".tar.xz
    mv libpng-"$latest_ver" libpng

    cd libpng || exit
    gzip -cd ../libpng-"$latest_ver"-apng.patch.gz | patch -p1

    cd /uny/sources || exit
    rm libpng-"$latest_ver".tar.xz
    rm libpng-"$latest_ver"-apng.patch.gz

    version_details
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" --disable-static

    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
