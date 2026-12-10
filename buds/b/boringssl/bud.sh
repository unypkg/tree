#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="boringssl"
pkggit="https://github.com/google/boringssl.git refs/heads/main"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "cmake" "ninja")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --sort="v:refname" $pkggit)"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    local commit_count
    commit_count="$(uny_git_commit_count "https://github.com/google/boringssl.git" "main")"
    latest_ver="${commit_count}.${latest_commit_id:0:7}"

    version_details


    git_clone_source_repo

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    mkdir build
    cd build || exit

    cmake .. -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC" -DBUILD_SHARED_LIBS=1 \
        -DCMAKE_INSTALL_LIBDIR=/uny/pkg/"$pkgname"/"$pkgver"/lib \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -G Ninja ..

    ninja
    ninja install

    ####################################################
}
