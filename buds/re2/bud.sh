#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="re2"
pkggit="https://github.com/google/re2.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "abseil-cpp" "cmake" "pcre" "python")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/[0-9-]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9-].*" | sed -e "s|/||" -e "s|-|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #cd "$pkg_git_repo_dir" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    cmake \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -DRE2_BUILD_TESTING=OFF \
        -DRE2_USE_ICU=OFF \
        -DBUILD_SHARED_LIBS=OFF \
        -DUSEPCRE=ON \
        .

    make -j"$(nproc)"

    make install
    make testinstall

    ####################################################
}
