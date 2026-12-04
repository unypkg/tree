#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="fmt"
pkggit="https://github.com/fmtlib/fmt.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "cmake" "ninja" "python")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.].*" | sed "s|/||")"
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

    mkdir build
    cd build || exit

    cmake -D CMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -D CMAKE_INSTALL_LIBDIR=/uny/pkg/"$pkgname"/"$pkgver"/lib \
        -D BUILD_SHARED_LIBS=ON \
        -D FMT_TEST=OFF \
        -G Ninja ..

    ninja
    ninja install

    ####################################################
}
